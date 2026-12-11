import AppKit
import Carbon.HIToolbox

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let catalog = CatalogStore()
    private lazy var panel = LauncherPanel(controller: LauncherViewController(catalog: catalog, usage: UsageStore()))
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        catalog.reloadAll()
        catalog.startWatching()
        let defaults = UserDefaults.standard
        let code = defaults.object(forKey: "hotKeyCode") as? Int ?? kVK_Space
        let modifiers = defaults.object(forKey: "hotKeyModifiers") as? Int ?? cmdKey
        hotKey = HotKey(
            keyCode: UInt32(truncatingIfNeeded: code),
            modifiers: UInt32(truncatingIfNeeded: modifiers)
        ) { [panel] in panel.toggle() }
        if hotKey == nil {
            NSLog("Sonic: could not register hotkey (code %ld, modifiers %ld)", code, modifiers)
        }
    }
}
