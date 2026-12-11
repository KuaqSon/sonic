import CoreServices
import Foundation
import Observation
import SonicCore

/// In-memory catalog of searchable items, grouped per scan root.
@Observable
@MainActor
final class CatalogStore {
    static let fileRoots = ["Desktop", "Documents", "Downloads"].map {
        FileManager.default.homeDirectoryForCurrentUser.appending(path: $0)
    }
    /// File roots that are symlinks, keyed by their resolved path: FSEvents reports resolved paths.
    /// Only `readlink` touches a non-symlink root, which does not list it (no permission prompt).
    private static let fileRootAliases: [String: URL] = Dictionary(
        fileRoots.compactMap { root in
            guard (try? FileManager.default.destinationOfSymbolicLink(atPath: root.path)) != nil,
                  let real = realpath(root.path, nil) else { return nil }
            defer { free(real) }
            return (String(cString: real), root)
        },
        uniquingKeysWith: { first, _ in first })
    private static let roots = defaultAppRoots + fileRoots
    private static let finder = Item(kind: .app, name: "Finder", url: finderURL)

    @ObservationIgnored private var byRoot: [URL: [Item]] = [:]
    /// All items, rebuilt on reload.
    @ObservationIgnored private(set) var items: [Item] = []
    /// While false, file roots are never read, so macOS shows no folder permission prompt.
    /// Persisted; the single source of truth for the settings window too.
    var filesEnabled: Bool {
        didSet { UserDefaults.standard.set(filesEnabled, forKey: "filesEnabled") }
    }

    init() {
        let defaults = UserDefaults.standard
        // Users onboarded before this key existed already had file scanning on.
        if defaults.object(forKey: "filesEnabled") == nil {
            defaults.set(defaults.bool(forKey: "onboarded"), forKey: "filesEnabled")
        }
        filesEnabled = defaults.bool(forKey: "filesEnabled")
    }

    func reloadAll() {
        for root in Self.roots where filesEnabled || !Self.fileRoots.contains(root) { byRoot[root] = Self.scan(root) }
        rebuild()
    }

    /// Rescans one known root (app or file root) and replaces only its items.
    func reload(root: URL) {
        // Standardize so a trailing slash (as in file-system event paths) still matches.
        let path = root.standardizedFileURL.path
        guard let known = Self.roots.first(where: { $0.standardizedFileURL.path == path }),
              filesEnabled || !Self.fileRoots.contains(known) else { return }
        byRoot[known] = Self.scan(known)
        rebuild()
    }

    /// Follows the file system: one FSEventStream over every root, delivered on the main queue.
    /// The store lives for the whole app, so the stream is never stopped or released.
    func startWatching() {
        var context = FSEventStreamContext(
            version: 0, info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil, release: nil, copyDescription: nil)
        let callback: FSEventStreamCallback = { _, info, count, eventPaths, eventFlags, _ in
            let paths = unsafeBitCast(eventPaths, to: NSArray.self) as? [String] ?? []
            let flags = Array(UnsafeBufferPointer(start: eventFlags, count: count))
            nonisolated(unsafe) let info = info
            MainActor.assumeIsolated {
                guard let info else { return }
                Unmanaged<CatalogStore>.fromOpaque(info).takeUnretainedValue().handle(paths: paths, flags: flags)
            }
        }
        // Missing roots (e.g. ~/Applications) are fine: FSEvents accepts nonexistent paths.
        let paths = Self.roots.map(\.path) as CFArray
        guard let stream = FSEventStreamCreate(
            nil, callback, &context, paths, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.5,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes)) else {
            NSLog("Sonic: could not create file system event stream")
            return
        }
        FSEventStreamSetDispatchQueue(stream, .main)
        if !FSEventStreamStart(stream) { NSLog("Sonic: could not start file system event stream") }
    }

    private func handle(paths: [String], flags: [FSEventStreamEventFlags]) {
        let resync = FSEventStreamEventFlags(
            kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagUserDropped
                | kFSEventStreamEventFlagKernelDropped | kFSEventStreamEventFlagRootChanged)
        if flags.contains(where: { $0 & resync != 0 }) { return reloadAll() }
        var seen = Set<String>()
        for path in paths {
            guard let root = Self.fileRootAliases[URL(filePath: path).standardizedFileURL.path]
                    ?? rootToReload(forEventPath: path, fileRoots: Self.fileRoots, appRoots: defaultAppRoots),
                  seen.insert(root.standardizedFileURL.path).inserted else { continue }
            reload(root: root)
        }
    }

    private static func scan(_ root: URL) -> [Item] {
        defaultAppRoots.contains(root) ? scanApps(roots: [root]) : scanChildren(of: root)
    }

    private func rebuild() {
        items = [Self.finder] + Self.roots.flatMap { byRoot[$0] ?? [] }
    }
}
