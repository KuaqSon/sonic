import Foundation
import Testing
@testable import SonicCore

@Test func highlight() {
    func h(_ q: String, _ n: String) -> String? { highlightRange(query: q, in: n).map { String(n[$0]) } }
    #expect(h("tai", "Tài liệu") == "Tài")
    #expect(h("tai", "Ta\u{300}i liệu") == "Ta\u{300}i")       // decomposed
    #expect(h("du", "Dự án Đức") == "Dự")                      // name start wins
    #expect(h("duc", "Dự án Đức") == "Đức")
    #expect(h("stu", "Visual Studio Code") == "Stu")
    #expect(h("i", "Tài-liệu i") == "i")                       // word start beats inside-word
    #expect(h("sual", "Visual Studio Code") == "sual")
    #expect(h("vsc", "Visual Studio Code") == nil)
    #expect(h("", "Xcode") == nil)
    #expect(h("bao cao", "Báo  cáo quý") == "Báo  cáo")        // whitespace runs collapse
    #expect(h("  tai ", "Tài liệu") == "Tài")                  // query is trimmed
}

@Test func kindLabels() {
    func item(_ k: ItemKind, _ p: String) -> Item { Item(kind: k, name: (p as NSString).lastPathComponent, url: URL(fileURLWithPath: p)) }
    #expect(kindLabel(for: item(.app, "/Applications/Xcode.app")) == "Application")
    #expect(kindLabel(for: item(.folder, "/Users/u/Documents/Dự án")) == "Folder")
    #expect(kindLabel(for: item(.file, "/Users/u/Downloads/a.b.pdf")) == "PDF")
    #expect(kindLabel(for: item(.file, "/Users/u/Desktop/Makefile")) == "File")
}
