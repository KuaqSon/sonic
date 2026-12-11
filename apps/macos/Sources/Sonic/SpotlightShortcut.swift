import Foundation
import SonicCore

/// Whether Spotlight's "Show Spotlight search" shortcut (symbolic hotkey 64) is on and bound to ⌘Space.
func spotlightHoldsCommandSpace() -> Bool {
    let hotKeys = UserDefaults(suiteName: "com.apple.symbolichotkeys")?.dictionary(forKey: "AppleSymbolicHotKeys")
    return spotlightEntryHoldsCommandSpace(hotKeys?["64"] as? [String: Any])
}
