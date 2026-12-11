import Testing
@testable import SonicCore

@Test func cocoaToCarbonModifiers() {
    // NSEvent.ModifierFlags raw values: shift 1<<17, control 1<<18, option 1<<19, command 1<<20.
    #expect(carbonModifiers(cocoa: 1 << 20) == 256)
    #expect(carbonModifiers(cocoa: 1 << 17) == 512)
    #expect(carbonModifiers(cocoa: 1 << 19) == 2048)
    #expect(carbonModifiers(cocoa: 1 << 18) == 4096)
    #expect(carbonModifiers(cocoa: 1 << 20 | 1 << 19) == 256 | 2048)
    #expect(carbonModifiers(cocoa: 0) == 0)
    #expect(carbonModifiers(cocoa: 1 << 16 | 1 << 23) == 0)  // caps lock, function: ignored
}

@Test func shortcutSymbols() {
    #expect(shortcutString(keyCode: 49, carbonModifiers: 256) == "⌘Space")
    #expect(shortcutString(keyCode: 49, carbonModifiers: 2048) == "⌥Space")
    #expect(shortcutString(keyCode: 0, carbonModifiers: 256 | 512 | 2048 | 4096) == "⌃⌥⇧⌘A")
    #expect(shortcutString(keyCode: 40, carbonModifiers: 4096) == "⌃K")
    #expect(shortcutString(keyCode: 122, carbonModifiers: 256) == "⌘F1")
    #expect(shortcutString(keyCode: 36, carbonModifiers: 256) == "⌘↩")
    #expect(shortcutString(keyCode: 999, carbonModifiers: 256) == "⌘#999")
}

@Test func spotlightEntry() {
    let cmdSpace: [String: Any] = ["parameters": [32, 49, 1_048_576], "type": "standard"]
    let optSpace: [String: Any] = ["parameters": [32, 49, 524_288], "type": "standard"]
    #expect(spotlightEntryHoldsCommandSpace(["enabled": true, "value": cmdSpace]))
    #expect(!spotlightEntryHoldsCommandSpace(["enabled": true, "value": optSpace]))
    #expect(!spotlightEntryHoldsCommandSpace(["enabled": false, "value": cmdSpace]))
    #expect(spotlightEntryHoldsCommandSpace(nil))
    #expect(spotlightEntryHoldsCommandSpace(["enabled": true]))
    #expect(spotlightEntryHoldsCommandSpace(["value": cmdSpace]))  // no enabled field: system default
}
