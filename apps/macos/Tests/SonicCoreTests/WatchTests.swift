import Foundation
import Testing
@testable import SonicCore

struct WatchTests {
    let fileRoots = ["/Users/u/Downloads", "/Users/u/Documents"]
    let appRoots = ["/Applications", "/System/Applications"]

    private func root(_ path: String) -> String? {
        rootToReload(forEventPath: path, fileRoots: fileRoots, appRoots: appRoots)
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
