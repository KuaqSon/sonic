/// True when version `a` is strictly newer than `b`, comparing dot-separated numbers
/// (a leading `v` is ignored, missing components count as 0). Anything unparseable → false.
public func isVersion(_ a: String, newerThan b: String) -> Bool {
    func parts(_ s: String) -> [UInt]? {
        let trimmed = s.hasPrefix("v") || s.hasPrefix("V") ? s.dropFirst() : Substring(s)
        let fields = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = fields.compactMap { UInt($0) }
        return numbers.count == fields.count ? numbers : nil
    }
    guard var x = parts(a), var y = parts(b) else { return false }
    let count = max(x.count, y.count)
    x += Array(repeating: 0, count: count - x.count)
    y += Array(repeating: 0, count: count - y.count)
    return y.lexicographicallyPrecedes(x)
}

/// Converts `NSEvent.ModifierFlags.rawValue` to a Carbon modifier mask (⌘ ⇧ ⌥ ⌃ only).
public func carbonModifiers(cocoa flags: UInt) -> Int {
    let pairs: [(cocoa: UInt, carbon: Int)] = [(1 << 20, 256), (1 << 17, 512), (1 << 19, 2048), (1 << 18, 4096)]
    return pairs.reduce(0) { flags & $1.cocoa != 0 ? $0 | $1.carbon : $0 }
}

/// Renders a Carbon key code and modifier mask as symbols, e.g. `⌘Space`.
public func shortcutString(keyCode: Int, carbonModifiers mask: Int) -> String {
    let symbols = [(4096, "⌃"), (2048, "⌥"), (512, "⇧"), (256, "⌘")]
    let prefix = symbols.filter { mask & $0.0 != 0 }.map(\.1).joined()
    return prefix + (keyNames[keyCode] ?? "#\(keyCode)")
}

// ponytail: US ANSI labels; on other layouts a letter key may show its US name. Use UCKeyTranslate if that matters.
private let keyNames: [Int: String] = [
    0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X", 8: "C", 9: "V", 11: "B", 12: "Q",
    13: "W", 14: "E", 15: "R", 16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5",
    24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0", 30: "]", 31: "O", 32: "U", 33: "[", 34: "I",
    35: "P", 37: "L", 38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",", 44: "/", 45: "N", 46: "M",
    47: ".", 50: "`",
    36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "⎋", 117: "⌦", 115: "↖", 119: "↘", 116: "⇞", 121: "⇟",
    123: "←", 124: "→", 125: "↓", 126: "↑",
    122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9",
    109: "F10", 103: "F11", 111: "F12",
]
