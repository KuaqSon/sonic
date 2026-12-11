import Testing
@testable import SonicCore

func s(_ q: String, _ k: String) -> Int? { matchScore(query: fold(q), key: fold(k)) }

@Test func tiers() {
    #expect(s("vis", "Visual Studio Code") == 400 - 18)
    #expect(s("stu", "Visual Studio Code") == 300 - 18)
    #expect(s("vsc", "Visual Studio Code") == 200 - 18)
    #expect(s("sual", "Visual Studio Code") == 100 - 18)
    #expect(s("vlcd", "Visual Studio Code") == 0 - 18)
    #expect(s("xyz", "Visual Studio Code") == nil)
    #expect(s("", "Safari") == nil)
    #expect(s("tai lieu", "Tài liệu thuế 2026") != nil)
    #expect(s("hop", "tai-lieu-hop.pdf") == 300 - 16)
}
@Test func shorterNameWins() { #expect(s("saf", "Safari")! > s("saf", "Safari Technology Preview")!) }
@Test func acronymSkipsSeparatorRuns() {
    #expect(s("rf", "Report - Final.pdf") == 200 - fold("Report - Final.pdf").count)
    #expect(matchScore(query: Array("a".utf8), key: Array(" -_.".utf8)) == nil)
}
