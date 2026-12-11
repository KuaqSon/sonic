import Foundation
import Testing
@testable import SonicCore

struct WatchTests {
    let fileRoots = [URL(filePath: "/Users/u/Downloads"), URL(filePath: "/Users/u/Documents")]
    let appRoots = [URL(filePath: "/Applications"), URL(filePath: "/System/Applications")]

    private func root(_ path: String) -> String? {
        rootToReload(forEventPath: path, fileRoots: fileRoots, appRoots: appRoots)?.path
    }

    @Test func exactFileRoot() { #expect(root("/Users/u/Downloads") == "/Users/u/Downloads") }
    @Test func fileRootTrailingSlash() { #expect(root("/Users/u/Documents/") == "/Users/u/Documents") }
    @Test func nestedUnderFileRoot() { #expect(root("/Users/u/Downloads/x/y") == nil) }
    @Test func exactAppRoot() { #expect(root("/Applications/") == "/Applications") }
    @Test func appSubfolder() { #expect(root("/Applications/Utilities/") == "/Applications") }
    @Test func insideAppBundle() {
        #expect(root("/Applications/Foo.app/Contents") == nil)
        #expect(root("/Applications/Foo.app") == nil)
        #expect(root("/Applications/Utilities/Bar.app/Contents/MacOS") == nil)
    }
    @Test func unrelated() { #expect(root("/tmp/whatever") == nil) }
}
