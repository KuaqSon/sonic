import Testing
@testable import SonicCore

@Test func versionComparison() {
    #expect(isVersion("0.2.0", newerThan: "0.1.9"))
    #expect(isVersion("0.10.0", newerThan: "0.9.0"))
    #expect(isVersion("v1.0", newerThan: "0.9.9"))
    #expect(isVersion("1.0.1", newerThan: "1.0"))
    #expect(!isVersion("0.1.0", newerThan: "0.1.0"))
    #expect(!isVersion("1.0", newerThan: "1.0.0"))
    #expect(!isVersion("v0.1.0", newerThan: "0.1.0"))
    #expect(!isVersion("0.1.9", newerThan: "0.2.0"))
    #expect(!isVersion("garbage", newerThan: "0.1.0"))
    #expect(!isVersion("1.x", newerThan: "0.1.0"))
    #expect(!isVersion("", newerThan: "0.1.0"))
    #expect(!isVersion("1.0", newerThan: "nope"))
}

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
