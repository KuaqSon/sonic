import Testing
@testable import SonicCore

@Test func foldCases() {
    #expect(fold("Tài liệu") == Array("tai lieu".utf8))
    #expect(fold("ĐƯỜNG Đi") == Array("duong di".utf8))
    #expect(fold("Ta\u{0300}i lie\u{0323}\u{0302}u") == fold("Tài liệu"))   // NFD
    #expect(fold("  a   b ") == Array("a b".utf8))
    #expect(fold("   ") == [])
    #expect(fold("日本語 📄") == Array("日本語 📄".utf8))
    #expect(fold("Visual Studio Code") == Array("visual studio code".utf8))
}
