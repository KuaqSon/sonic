import Foundation

public let defaultAppRoots: [URL] = [
    URL(filePath: "/Applications"),
    URL(filePath: "/System/Applications"),
    FileManager.default.homeDirectoryForCurrentUser.appending(path: "Applications"),
    URL(filePath: "/System/Library/CoreServices/Applications"),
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
        items.append(Item(kind: .app, name: name.hasSuffix(".app") ? String(name.dropLast(4)) : name, url: url))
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
