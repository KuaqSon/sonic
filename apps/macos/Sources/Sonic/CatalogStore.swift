import Foundation
import SonicCore

/// In-memory catalog of searchable items, grouped per scan root.
@MainActor
final class CatalogStore {
    private static let fileRoots = ["Desktop", "Documents", "Downloads"].map {
        FileManager.default.homeDirectoryForCurrentUser.appending(path: $0)
    }
    private static let roots = defaultAppRoots + fileRoots
    private static let finder = Item(kind: .app, name: "Finder", url: finderURL)

    private var byRoot: [URL: [Item]] = [:]
    /// All items, rebuilt on reload.
    private(set) var items: [Item] = []

    func reloadAll() {
        for root in Self.roots { byRoot[root] = Self.scan(root) }
        rebuild()
    }

    /// Rescans one known root (app or file root) and replaces only its items.
    func reload(root: URL) {
        guard Self.roots.contains(root) else { return }
        byRoot[root] = Self.scan(root)
        rebuild()
    }

    private static func scan(_ root: URL) -> [Item] {
        defaultAppRoots.contains(root) ? scanApps(roots: [root]) : scanChildren(of: root)
    }

    private func rebuild() {
        items = [Self.finder] + Self.roots.flatMap { byRoot[$0] ?? [] }
    }
}
