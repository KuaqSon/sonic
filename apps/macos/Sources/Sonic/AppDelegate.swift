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
    /// The app that was frontmost before settings opened; gets focus back when settings closes.
    private var previousApp: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        catalog.reloadAll()
        catalog.startWatching()
        let registered = registerHotKey()
        let spotlightConflict = settings.keyCode == kVK_Space && settings.modifiers == cmdKey
            && spotlightHoldsCommandSpace()
        // The launcher cannot open in these cases, so settings is the only way in.
        if !registered || spotlightConflict { showSettings(nil) }
        Task { settings.updateURL = await checkForUpdate() }
    }

    /// Opening Sonic.app again (Finder, Spotlight, `open`) shows settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings(nil)
        return false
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
        if modifiers & (cmdKey | optionKey | controlKey) == 0 {
            if event.keyCode == kVK_Escape { stopRecording() }
            return  // a shortcut needs ⌘, ⌥ or ⌃ (Shift alone is not enough); keep waiting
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
        if let front = NSWorkspace.shared.frontmostApplication, front != .current { previousApp = front }
        // Only the settings window makes Sonic a regular, active app; the launcher never activates it.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func makeSettingsWindow() -> NSWindow {
        let window = SettingsWindow(contentViewController: NSHostingController(rootView: SettingsView(model: settings, app: self)))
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

    /// The key monitor only sees events while Sonic is active, so recording must not outlive focus.
    func windowDidResignKey(_ notification: Notification) {
        stopRecording()
    }

    func windowWillClose(_ notification: Notification) {
        stopRecording()
        NSApp.setActivationPolicy(.accessory)
        if NSApp.isActive, let previousApp, !previousApp.isTerminated {
            NSApp.yieldActivation(to: previousApp)
            previousApp.activate()
        }
        previousApp = nil
    }
}

/// There is no main menu, so the settings window maps ⌘W and ⌘Q itself.
private final class SettingsWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command else {
            return super.performKeyEquivalent(with: event)
        }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "w": performClose(nil)
        case "q": NSApp.terminate(nil)
        default: return super.performKeyEquivalent(with: event)
        }
        return true
    }
}
