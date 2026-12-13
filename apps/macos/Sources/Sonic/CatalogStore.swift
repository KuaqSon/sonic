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
    // Plain paths, computed once: the event callback compares strings instead of building URLs per path.
    private static let fileRootPaths = fileRoots.map(\.standardizedFileURL.path)
    private static let appRootPaths = defaultAppRoots.map(\.standardizedFileURL.path)
    private static let rootsByPath = Dictionary(
        roots.map { ($0.standardizedFileURL.path, $0) }, uniquingKeysWith: { first, _ in first })
    private static let finder = Item(kind: .app, name: "Finder", url: finderURL)
    /// Serial, so scan results reach the main thread in the order they were requested.
    private static let scanQueue = DispatchQueue(label: "dev.qson.sonic.scan", qos: .userInitiated)

    /// Called on the main thread after `items` changed; `appsChanged` when an app root was rescanned.
    @ObservationIgnored var onChange: ((_ appsChanged: Bool) -> Void)?
    @ObservationIgnored private var byRoot: [URL: [Item]] = [:]
    /// All items, rebuilt after each scan; empty until the first scan lands.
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
        rescan(Self.roots)
    }

    /// Rescans one known root (app or file root) and replaces only its items.
    func reload(root: URL) {
        // Standardize so a trailing slash still matches.
        if let known = Self.rootsByPath[root.standardizedFileURL.path] { rescan([known]) }
    }

    /// Reads the roots off the main thread, then swaps their items in on the main thread.
    private func rescan(_ roots: [URL]) {
        let roots = roots.filter { filesEnabled || !Self.fileRoots.contains($0) }
        if roots.isEmpty { return }
        Self.scanQueue.async {
            let scanned = roots.map { ($0, Self.scan($0)) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self.apply(scanned) }
            }
        }
    }

    private func apply(_ scanned: [(root: URL, items: [Item])]) {
        for (root, items) in scanned { byRoot[root] = items }
        items = [Self.finder] + Self.roots.flatMap { byRoot[$0] ?? [] }
        onChange?(scanned.contains { defaultAppRoots.contains($0.root) })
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
        var roots: [URL] = []
        for path in paths {
            let trimmed = path.utf8.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
            guard let root = Self.fileRootAliases[trimmed]
                    ?? rootToReload(forEventPath: trimmed, fileRoots: Self.fileRootPaths, appRoots: Self.appRootPaths)
                        .flatMap({ Self.rootsByPath[$0] }),
                  !roots.contains(root) else { continue }
            roots.append(root)
        }
        rescan(roots)
    }

    nonisolated private static func scan(_ root: URL) -> [Item] {
        defaultAppRoots.contains(root) ? scanApps(roots: [root]) : scanChildren(of: root)
    }
}
