import Foundation

/// First contiguous occurrence of `query` in `name`, compared the way `fold` compares
/// (case, diacritics, đ→d). Prefers the start of the name, then a word start
/// (after space - _ .), then anywhere. nil when the query is empty or has no contiguous occurrence.
public func highlightRange(query: String, in name: String) -> Range<String.Index>? {
    let q = fold(query)
    if q.isEmpty { return nil }

    var bytes: [UInt8] = []
    var owner: [Int] = []          // folded byte -> index into `chars`
    var starts: [Bool] = []        // folded byte is the first byte of its character
    let chars = Array(name)
    for (i, c) in chars.enumerated() {
        // Like `fold`: a run of whitespace is one space, leading whitespace is dropped.
        if c.isWhitespace, bytes.last ?? 0x20 == 0x20 { continue }
        let f = c.isWhitespace ? [UInt8(ascii: " ")] : fold(String(c))
        bytes += f
        owner += Array(repeating: i, count: f.count)
        starts += f.indices.map { $0 == 0 }
    }
    guard bytes.count >= q.count else { return nil }

    let separators: Set<Character> = [" ", "-", "_", "."]
    var wordStart: Int?, anywhere: Int?
    for b in 0...(bytes.count - q.count) where starts[b] && bytes[b] == q[0] && bytes[b..<b + q.count].elementsEqual(q) {
        let c = owner[b]
        if c == 0 { wordStart = b; break }
        if separators.contains(chars[c - 1]) { wordStart = wordStart ?? b } else { anywhere = anywhere ?? b }
    }
    guard let b = wordStart ?? anywhere else { return nil }
    // Map the character indices back to String indices.
    var idx = name.startIndex
    for _ in 0..<owner[b] { idx = name.index(after: idx) }
    var end = idx
    for _ in owner[b]...owner[b + q.count - 1] { end = name.index(after: end) }
    return idx..<end
}

/// "Application", "Folder", or the uppercased path extension for files ("File" when there is none).
public func kindLabel(for item: Item) -> String {
    switch item.kind {
    case .app: "Application"
    case .folder: "Folder"
    case .file:
        item.url.pathExtension.isEmpty ? "File" : item.url.pathExtension.uppercased()
    }
}
