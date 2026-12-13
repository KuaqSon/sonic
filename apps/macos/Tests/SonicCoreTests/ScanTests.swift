import Foundation
import Testing
@testable import SonicCore

// Outside `ScanTests`: it needs no fixture, so it creates no temp directory to clean up.
@Test func missingDirIsEmpty() {
    #expect(scanChildren(of: URL(filePath: "/nonexistent-xyz")).isEmpty)
}

struct ScanTests {
    let tmp: URL

    init() throws {
        tmp = FileManager.default.temporaryDirectory.appending(path: "sonic-scan-\(UUID().uuidString)")
        let fm = FileManager.default
        for d in ["Sub", "Fake.app", "Tools/Inner.app"] {
            try fm.createDirectory(at: tmp.appending(path: d), withIntermediateDirectories: true)
        }
        try Data().write(to: tmp.appending(path: "a.txt"))
        try Data().write(to: tmp.appending(path: ".hidden"))
        try Data().write(to: tmp.appending(path: "Sub/deep.txt"))
    }

    @Test func childrenOneLevelNoHidden() {
        defer { try? FileManager.default.removeItem(at: tmp) }
        let items = scanChildren(of: tmp)
        #expect(Set(items.map(\.name)) == ["a.txt", "Sub", "Fake.app", "Tools"])
        #expect(items.first { $0.name == "Sub" }?.kind == .folder)
        #expect(items.first { $0.name == "a.txt" }?.kind == .file)
        #expect(items.first { $0.name == "Fake.app" }?.kind == .file)
        #expect(items.allSatisfy { $0.name.isContiguousUTF8 })  // bridged names sort ~60x slower
    }

    @Test func appsWithOneSublevel() {
        defer { try? FileManager.default.removeItem(at: tmp) }
        let apps = scanApps(roots: [tmp])
        #expect(Set(apps.map(\.name)) == ["Fake", "Inner"])
        #expect(apps.allSatisfy { $0.kind == .app })
    }
}
