import Foundation

/// Lowercases, strips diacritics (including Vietnamese `đ` -> `d`), collapses
/// whitespace runs to one space, trims the ends, and returns UTF-8 bytes.
public func fold(_ s: String) -> [UInt8] {
    let folded = s
        .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        .replacingOccurrences(of: "đ", with: "d")
    return Array(folded.split(whereSeparator: \.isWhitespace).joined(separator: " ").utf8)
}
