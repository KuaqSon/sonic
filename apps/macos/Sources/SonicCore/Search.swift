import Foundation

public struct Usage: Codable, Sendable {
    public var count: Int
    public var lastUsed: Date

    public init(count: Int, lastUsed: Date) {
        self.count = count
        self.lastUsed = lastUsed
    }
}

/// min(count, 10) * 10, plus 100 if used within a day, 50 within 7 days, 20 within 30 days.
public func usageBonus(_ u: Usage?, now: Date) -> Int {
    guard let u else { return 0 }
    let age = now.timeIntervalSince(u.lastUsed)
    let day = 86400.0
    let recency = age < day ? 100 : age < 7 * day ? 50 : age < 30 * day ? 20 : 0
    return min(u.count, 10) * 10 + recency
}

/// Best score of `q` against `key`. A query of several words also matches them in any order:
/// every word must match, and the weakest word sets the score.
private func score(_ q: [UInt8], words: [[UInt8]], key: [UInt8]) -> Int? {
    let whole = matchScore(query: q, key: key)
    guard words.count > 1 else { return whole }
    var weakest = Int.max
    for word in words {
        guard let s = matchScore(query: word, key: key) else { return whole }
        weakest = min(weakest, s)
    }
    return max(whole ?? weakest, weakest)
}

/// Ranked search: matching apps first (up to `maxApps`), then files and folders (up to `maxFiles`).
/// Each group is sorted by `matchScore + usageBonus` descending, ties by name, then path, ascending.
/// `usage` is keyed by `url.path`.
public func search(
    query: String, in items: [Item], usage: [String: Usage], now: Date,
    maxApps: Int = 6, maxFiles: Int = 12
) -> [Item] {
    let q = fold(query)
    if q.isEmpty { return [] }

    // (score, index) pairs only; no per-item allocation. Path lookup only for matches.
    var apps: [(score: Int, index: Int)] = []
    var others: [(score: Int, index: Int)] = []
    let words = q.split(separator: 0x20).map(Array.init)
    for i in items.indices {
        let named = score(q, words: words, key: items[i].key)
        let aliased = items[i].aliasKey.flatMap { score(q, words: words, key: $0) }
        guard var score = [named, aliased].compactMap({ $0 }).max() else { continue }
        if !usage.isEmpty { score += usageBonus(usage[items[i].url.path], now: now) }
        if items[i].kind == .app { apps.append((score, i)) } else { others.append((score, i)) }
    }

    func top(_ hits: [(score: Int, index: Int)], _ limit: Int) -> [Item] {
        hits.sorted {
            let (a, b) = (items[$0.index], items[$1.index])
            return $0.score != $1.score ? $0.score > $1.score
                : a.name != b.name ? a.name < b.name : a.url.path < b.url.path
        }.prefix(max(limit, 0)).map { items[$0.index] }
    }
    return top(apps, maxApps) + top(others, maxFiles)
}

/// Items with usage data, most recently used first; apps (up to maxApps) then files and folders (up to maxFiles).
public func recents(in items: [Item], usage: [String: Usage], maxApps: Int = 5, maxFiles: Int = 3) -> [Item] {
    var used: [Item] = []
    var lastUsed: [String: Date] = [:]
    for it in items { if let u = usage[it.url.path] { used.append(it); lastUsed[it.url.path] = u.lastUsed } }
    used.sort { a, b in
        let (da, db) = (lastUsed[a.url.path]!, lastUsed[b.url.path]!)
        if da != db { return da > db }
        return a.name != b.name ? a.name < b.name : a.url.path < b.url.path
    }
    let apps: [Item] = used.filter { $0.kind == .app }
    let others: [Item] = used.filter { $0.kind != .app }
    return Array(apps.prefix(max(maxApps, 0))) + Array(others.prefix(max(maxFiles, 0)))
}
