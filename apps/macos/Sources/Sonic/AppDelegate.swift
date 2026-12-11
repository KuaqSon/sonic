import AppKit
import Carbon.HIToolbox
import SonicCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let catalog = CatalogStore()
    private lazy var panel = LauncherPanel(controller: LauncherViewController(catalog: catalog, usage: UsageStore()))
    private var hotKey: HotKey?
    private let settings = SettingsModel()
    private var settingsWindow: NSWindow?
    private var recordMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        catalog.reloadAll()
        catalog.startWatching()
        registerHotKey()
        Task { settings.updateURL = await checkForUpdate() }
    }

    // MARK: Hotkey

    /// (Re)registers the shortcut stored in `settings`, replacing any current registration.
    @discardableResult
    private func registerHotKey() -> Bool {
        hotKey = nil  // unregister first: one Carbon handler at a time
        hotKey = HotKey(
            keyCode: UInt32(truncatingIfNeeded: settings.keyCode),
            modifiers: UInt32(truncatingIfNeeded: settings.modifiers)
        ) { [panel] in panel.toggle() }
        settings.hotKeyRegistered = hotKey != nil
        if hotKey == nil {
            NSLog("Sonic: could not register hotkey (code %ld, modifiers %ld)", settings.keyCode, settings.modifiers)
        }
        return hotKey != nil
    }

    /// Records the next key press with a modifier as the new shortcut. The hotkey is off meanwhile,
    /// so pressing the current shortcut is captured instead of toggling the launcher.
    func startRecording() {
        guard recordMonitor == nil else { return }
        hotKey = nil
        settings.isRecording = true
        recordMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.record(event) }
            return nil
        }
    }

    /// Ends recording without a change and turns the current hotkey back on.
    func stopRecording() {
        guard endRecording() else { return }
        registerHotKey()
    }

    private func endRecording() -> Bool {
        guard let recordMonitor else { return false }
        NSEvent.removeMonitor(recordMonitor)
        self.recordMonitor = nil
        settings.isRecording = false
        return true
    }

    private func record(_ event: NSEvent) {
        let modifiers = carbonModifiers(cocoa: event.modifierFlags.rawValue)
        if modifiers == 0 {
            if event.keyCode == kVK_Escape { stopRecording() }
            return  // a shortcut needs at least one modifier; keep waiting
        }
        _ = endRecording()
        changeShortcut(keyCode: Int(event.keyCode), modifiers: modifiers)
    }

    /// Switches to a new shortcut; on failure keeps (and re-registers) the old one.
    private func changeShortcut(keyCode: Int, modifiers: Int) {
        let old = (settings.keyCode, settings.modifiers)
        (settings.keyCode, settings.modifiers) = (keyCode, modifiers)
        if registerHotKey() {
            settings.rejectedShortcut = nil
            UserDefaults.standard.set(keyCode, forKey: "hotKeyCode")
            UserDefaults.standard.set(modifiers, forKey: "hotKeyModifiers")
        } else {
            settings.rejectedShortcut = settings.shortcut
            (settings.keyCode, settings.modifiers) = old
            registerHotKey()
        }
    }

    // MARK: Settings window

    /// Sent up the responder chain by ⌘, in the launcher panel.
    @objc func showSettings(_ sender: Any?) {
        panel.hide()
        let window = settingsWindow ?? makeSettingsWindow()
        // Only the settings window makes Sonic a regular, active app; the launcher never activates it.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makeSettingsWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: settings, app: self)))
        window.title = "Cài đặt Sonic"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        settingsWindow = window
        return window
    }

    func windowDidBecomeKey(_ notification: Notification) {
        settings.refresh()
    }

    func windowWillClose(_ notification: Notification) {
        stopRecording()
        NSApp.setActivationPolicy(.accessory)
    }
}
