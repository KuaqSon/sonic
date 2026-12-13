import Foundation

public let defaultAppRoots: [URL] = [
    URL(filePath: "/Applications"),
    URL(filePath: "/System/Applications"),
    FileManager.default.homeDirectoryForCurrentUser.appending(path: "Applications"),
    URL(filePath: "/System/Library/CoreServices/Applications"),
    // Safari lives here; its /Applications entry is a hidden symlink, which the scan skips.
    URL(filePath: "/System/Cryptexes/App/System/Applications"),
]

public let finderURL = URL(filePath: "/System/Library/CoreServices/Finder.app")

private func contents(of dir: URL) -> [URL] {
    (try? FileManager.default.contentsOfDirectory(
        at: dir,
        includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey],
        options: [.skipsHiddenFiles])) ?? []
}

/// Direct children of `dir`; read errors yield `[]`.
public func scanChildren(of dir: URL) -> [Item] {
    contents(of: dir).map { url in
        let v = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        let isFolder = v?.isDirectory == true && v?.isPackage != true
        return Item(kind: isFolder ? .folder : .file, name: url.lastPathComponent, url: url)
    }
}

/// `.app` bundles in each root and one subdirectory level below it.
public func scanApps(roots: [URL]) -> [Item] {
    var seen = Set<String>()
    var items: [Item] = []
    func add(_ url: URL) {
        guard seen.insert(url.path).inserted else { return }
        let name = FileManager.default.displayName(atPath: url.path)
        items.append(Item(
            kind: .app, name: name.hasSuffix(".app") ? String(name.dropLast(4)) : name, url: url,
            alias: url.deletingPathExtension().lastPathComponent))
    }
    for root in roots {
        for url in contents(of: root) {
            if url.pathExtension == "app" {
                add(url)
            } else if (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
                contents(of: url).filter { $0.pathExtension == "app" }.forEach(add)
            }
        }
    }
    return items
}

/// The root to rescan for a file-system event on directory `path`, or nil to ignore it.
/// File roots react only to themselves (children only are cataloged); app roots also react
/// to a one-level non-`.app` subfolder. Bundle-internal paths are ignored.
/// Roots are plain paths without a trailing slash; this runs for every event path, so it builds no URLs.
public func rootToReload(forEventPath path: String, fileRoots: [String], appRoots: [String]) -> String? {
    var p = Substring(path)
    while p.utf8.count > 1, p.last == "/" { p.removeLast() }
    if let hit = fileRoots.first(where: { $0 == p }) { return hit }
    let parent = p[..<(p.lastIndex(of: "/") ?? p.startIndex)]
    return appRoots.first { $0 == p || ($0 == parent && !p.hasSuffix(".app")) }
}
