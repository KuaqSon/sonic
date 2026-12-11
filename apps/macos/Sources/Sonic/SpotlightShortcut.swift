import Foundation

/// Whether Spotlight's "Show Spotlight search" shortcut (symbolic hotkey 64, ⌘Space by default) is on.
/// A missing entry means the system default, which is enabled.
func spotlightHoldsCommandSpace() -> Bool {
    let hotKeys = UserDefaults(suiteName: "com.apple.symbolichotkeys")?.dictionary(forKey: "AppleSymbolicHotKeys")
    let entry = hotKeys?["64"] as? [String: Any]
    return entry?["enabled"] as? Bool ?? true
}
