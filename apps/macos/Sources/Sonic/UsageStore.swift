import Foundation
import SonicCore

/// Open counts per item path, persisted as JSON in UserDefaults.
@MainActor
final class UsageStore {
    private static let key = "usage"
    private(set) var all: [String: Usage]

    init() {
        let data = UserDefaults.standard.data(forKey: Self.key)
        all = data.flatMap { try? JSONDecoder().decode([String: Usage].self, from: $0) } ?? [:]
    }

    func record(_ item: Item) {
        let now = Date.now
        all[item.url.path, default: Usage(count: 0, lastUsed: now)].count += 1
        all[item.url.path]?.lastUsed = now
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
