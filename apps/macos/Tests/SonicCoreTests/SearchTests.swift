import Foundation
import Testing
@testable import SonicCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)

private func item(_ kind: ItemKind, _ name: String) -> Item {
    Item(kind: kind, name: name, url: URL(fileURLWithPath: "/tmp/\(name)"))
}

@Test func appsBeforeFiles() {
    let file = item(.file, "safari-notes.txt")
    let app = item(.app, "Safari.app")
    let r = search(query: "saf", in: [file, app], usage: [:], now: now)
    #expect(r.map(\.name) == ["Safari.app", "safari-notes.txt"])
}

@Test func blankQueryIsEmpty() {
    #expect(search(query: "   ", in: [item(.app, "Safari")], usage: [:], now: now).isEmpty)
}

@Test func usageLiftsItem() {
    let a = item(.app, "Alpha1"), b = item(.app, "Alpha2")
    let usage = [b.url.path: Usage(count: 5, lastUsed: now)]
    #expect(search(query: "alp", in: [a, b], usage: usage, now: now).map(\.name) == ["Alpha2", "Alpha1"])
    #expect(search(query: "alp", in: [a, b], usage: [:], now: now).map(\.name) == ["Alpha1", "Alpha2"])
}

@Test func bonusValues() {
    #expect(usageBonus(nil, now: now) == 0)
    #expect(usageBonus(Usage(count: 3, lastUsed: now), now: now) == 130)
    #expect(usageBonus(Usage(count: 99, lastUsed: now.addingTimeInterval(-40 * 86400)), now: now) == 100)
    #expect(usageBonus(Usage(count: 0, lastUsed: now.addingTimeInterval(-3 * 86400)), now: now) == 50)
    #expect(usageBonus(Usage(count: 0, lastUsed: now.addingTimeInterval(-20 * 86400)), now: now) == 20)
}

@Test func limits() {
    let apps = (0..<20).map { item(.app, "App\($0)") }
    let files = (0..<30).map { item($0 % 2 == 0 ? .file : .folder, "app-file\($0)") }
    let r = search(query: "app", in: apps + files, usage: [:], now: now)
    #expect(r.count == 18)
    #expect(r.prefix(6).allSatisfy { $0.kind == .app })
    #expect(r.dropFirst(6).allSatisfy { $0.kind != .app })
}

#if !DEBUG
// Needs optimizations: run with `swift test -c release`.
@Test(.timeLimit(.minutes(1))) func fiftyThousandItemsUnder16ms() {
    let items = (0..<50_000).map { item(.file, "report-\($0)-final.pdf") }
    _ = search(query: "rep fin", in: items, usage: [:], now: now)
    let clock = ContinuousClock()
    let total = clock.measure {
        for _ in 0..<20 { _ = search(query: "rep fin", in: items, usage: [:], now: now) }
    }
    let average = total / 20
    print("average search time:", average)
    #expect(average < .milliseconds(16))
}
#endif

@Test func sameNameTieBreaksByPath() {
    let b = Item(kind: .file, name: "notes.txt", url: URL(fileURLWithPath: "/b/notes.txt"))
    let a = Item(kind: .file, name: "notes.txt", url: URL(fileURLWithPath: "/a/notes.txt"))
    #expect(search(query: "notes", in: [b, a], usage: [:], now: now).map(\.url.path) == ["/a/notes.txt", "/b/notes.txt"])
}

@Test func recentsOrderAndCaps() {
    let now = Date(timeIntervalSince1970: 1_000_000)
    func app(_ n: String) -> Item { Item(kind: .app, name: n, url: URL(fileURLWithPath: "/Applications/\(n).app")) }
    func file(_ n: String) -> Item { Item(kind: .file, name: n, url: URL(fileURLWithPath: "/Users/u/Desktop/\(n)")) }
    let apps = (0..<7).map { app("A\($0)") }
    let files = (0..<5).map { file("f\($0).txt") }
    var usage: [String: Usage] = [:]
    for (i, it) in (apps + files).enumerated() {
        usage[it.url.path] = Usage(count: 1, lastUsed: now.addingTimeInterval(Double(i)))
    }
    usage["/gone"] = Usage(count: 9, lastUsed: now.addingTimeInterval(999))
    let r = recents(in: apps + files + [app("Unused")], usage: usage)
    #expect(r.map(\.name) == ["A6", "A5", "A4", "A3", "A2", "f4.txt", "f3.txt", "f2.txt"])
    #expect(recents(in: apps, usage: [:]).isEmpty)
}

@Test func wordsInAnyOrder() {
    let items = [item(.file, "Report Final.pdf"), item(.file, "Final notes.txt")]
    #expect(search(query: "final report", in: items, usage: [:], now: now).map(\.name) == ["Report Final.pdf"])
    #expect(search(query: "rep fin", in: items, usage: [:], now: now).map(\.name) == ["Report Final.pdf"])
}

@Test func aliasMatches() {
    let app = Item(kind: .app, name: "Máy tính", url: URL(fileURLWithPath: "/Applications/Calculator.app"), alias: "Calculator")
    #expect(search(query: "calc", in: [app], usage: [:], now: now).map(\.name) == ["Máy tính"])
    #expect(search(query: "may", in: [app], usage: [:], now: now).map(\.name) == ["Máy tính"])
}

@Test func safariRootIsScanned() {
    #expect(defaultAppRoots.contains(URL(filePath: "/System/Cryptexes/App/System/Applications")))
}
