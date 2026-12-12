import AppKit
import Carbon.HIToolbox
import SonicCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let catalog = CatalogStore()
    private lazy var panel = LauncherPanel(controller: LauncherViewController(catalog: catalog, usage: UsageStore()))
    private var hotKey: HotKey?
    private lazy var settings = SettingsModel(catalog: catalog)
    private var settingsWindow: NSWindow?
    private let onboarding = OnboardingModel()
    private var onboardingWindow: NSWindow?
    private var recordMonitor: Any?
    /// The app that was frontmost before settings opened; gets focus back when settings closes.
    private var previousApp: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // First run: explain before macOS asks for folder access; until the user agrees only apps are scanned.
        let onboarded = UserDefaults.standard.bool(forKey: "onboarded")
        catalog.reloadAll()
        catalog.startWatching()
        registerHotKey()
        if !onboarded { showOnboarding() } else { showSettingsIfUnreachable() }
        if settings.checkUpdates { checkUpdateNow() }
    }

    /// Checks GitHub for a newer release; the settings window shows the result.
    func checkUpdateNow() {
        guard !settings.isCheckingUpdate else { return }
        settings.isCheckingUpdate = true
        Task {
            settings.update = await checkForUpdate()
            settings.isCheckingUpdate = false
        }
    }

    /// The launcher cannot open when the hotkey is unregistered or Spotlight holds ⌘Space, so settings is the only way in.
    private func showSettingsIfUnreachable() {
        let spotlightConflict = settings.keyCode == kVK_Space && settings.modifiers == cmdKey
            && spotlightHoldsCommandSpace()
        if !settings.hotKeyRegistered || spotlightConflict { showSettings(nil) }
    }

    /// Opening Sonic.app again (Finder, Spotlight, `open`) shows settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if UserDefaults.standard.bool(forKey: "onboarded") { showSettings(nil) } else { showOnboarding() }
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
        present(settingsWindow ?? makeUtilityWindow())
    }

    private func showOnboarding() {
        onboarding.granted = catalog.filesEnabled  // consent given earlier; no probing happens otherwise
        onboarding.refresh()
        present(onboardingWindow ?? makeOnboardingWindow())
    }

    /// Shows a window; only windows make Sonic a regular, active app.
    private func present(_ window: NSWindow) {
        panel.hide()
        if let front = NSWorkspace.shared.frontmostApplication, front != .current { previousApp = front }
        // The launcher never activates the app.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func makeUtilityWindow() -> NSWindow {
        let window = makeWindow(title: "Cài đặt Sonic", root: SettingsView(model: settings, app: self))
        settingsWindow = window
        return window
    }

    private func makeOnboardingWindow() -> NSWindow {
        let window = makeWindow(title: "Chào mừng đến với Sonic", root: OnboardingView(model: onboarding, settings: settings, app: self), ignoresSafeArea: true)
        window.titleVisibility = .hidden
        onboardingWindow = window
        return window
    }

    private func makeWindow(title: String, root: some View, ignoresSafeArea: Bool = false) -> NSWindow {
        let content = root.background(VisualEffectBackground().ignoresSafeArea())
        let host = NSHostingController(rootView: content)
        if ignoresSafeArea { host.safeAreaRegions = [] }  // window height = content height, no title-bar inset
        let window = UtilityWindow(contentViewController: host)
        window.title = title
        // Content runs under a transparent title bar; only the close button stays.
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    /// Enables file scanning and reads the folders; macOS shows its permission prompts here.
    func grantFolderAccess() {
        catalog.filesEnabled = true
        catalog.reloadAll()
        onboarding.granted = true
        onboarding.refresh()
        settings.refresh()
    }

    /// A skipped folder step stays skipped (apps only) until "Cấp quyền" in settings.
    func finishOnboarding() {
        UserDefaults.standard.set(true, forKey: "onboarded")
        // Settings first: while it is visible, closing the guide keeps the remembered previous app.
        showSettingsIfUnreachable()
        onboardingWindow?.close()
    }

    /// "Để sau": closes the guide without marking it done, so it shows again at the next launch.
    func postponeOnboarding() {
        showSettingsIfUnreachable()
        onboardingWindow?.close()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        if notification.object as? NSWindow === onboardingWindow { onboarding.refresh() } else { settings.refresh() }
        // Access allowed later in System Settings fires no file-system event, so rescan here.
        if catalog.filesEnabled { for root in CatalogStore.fileRoots { catalog.reload(root: root) } }
    }

    /// The key monitor only sees events while Sonic is active, so recording must not outlive focus.
    func windowDidResignKey(_ notification: Notification) {
        stopRecording()
    }

    func windowWillClose(_ notification: Notification) {
        stopRecording()
        let closing = notification.object as? NSWindow
        if [settingsWindow, onboardingWindow].contains(where: { $0 !== closing && $0?.isVisible == true }) { return }
        NSApp.setActivationPolicy(.accessory)
        if NSApp.isActive {
            if let previousApp, !previousApp.isTerminated {
                NSApp.yieldActivation(to: previousApp)
                previousApp.activate()
            } else {
                NSApp.deactivate()  // not hide(): a hidden app could keep the launcher panel from showing
            }
        }
        previousApp = nil
    }
}

/// There is no main menu, so the settings and onboarding windows map ⌘W and ⌘Q itself.
private final class UtilityWindow: NSWindow {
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

/// Behind-window blur used as the background of the settings and onboarding windows.
private struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
