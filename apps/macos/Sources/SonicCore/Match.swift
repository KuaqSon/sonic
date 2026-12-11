/// Scores `query` against `key` (both already passed through `fold`).
/// Returns nil for an empty query or when the query is not a subsequence of the key.
/// Tiers: prefix 400, word start 300, acronym 200, substring 100, subsequence 0;
/// minus min(key.count, 50) so shorter keys win.
public func matchScore(query: [UInt8], key: [UInt8]) -> Int? {
    let n = query.count, m = key.count
    if n == 0 || n > m { return nil }

    @inline(__always) func isSeparator(_ b: UInt8) -> Bool {
        b == 0x20 || b == 0x2D || b == 0x5F || b == 0x2E  // space - _ .
    }
    @inline(__always) func matches(at start: Int) -> Bool {
        if start + n > m { return false }
        for j in 0..<n where key[start + j] != query[j] { return false }
        return true
    }

    var base: Int?
    if matches(at: 0) {
        base = 400
    } else {
        // Word start and substring in one scan.
        var substring = false
        var i = 1
        while i + n <= m {
            if matches(at: i) {
                if isSeparator(key[i - 1]) { base = 300; break }
                substring = true
            }
            i += 1
        }
        if base == nil {
            // Acronym: query bytes are the first bytes of consecutive words. A word starts at
            // index 0 or at the first non-separator after a run of separators.
            var start = 0
            acronym: while start < m {
                var qi = 0, p = start
                while key[p] == query[qi] {
                    qi += 1
                    if qi == n { base = 200; break acronym }
                    while p < m && !isSeparator(key[p]) { p += 1 }
                    while p < m && isSeparator(key[p]) { p += 1 }
                    if p >= m { break }
                }
                while start < m && !isSeparator(key[start]) { start += 1 }
                while start < m && isSeparator(key[start]) { start += 1 }
            }
            if base == nil {
                if substring {
                    base = 100
                } else {
                    var qi = 0
                    for b in key where b == query[qi] {
                        qi += 1
                        if qi == n { break }
                    }
                    if qi == n { base = 0 }
                }
            }
        }
    }
    guard let base else { return nil }
    return base - min(m, 50)
}
