import Testing
@testable import SonicCore

@Test func versionComparison() {
    #expect(isVersion("0.2.0", newerThan: "0.1.9"))
    #expect(isVersion("0.10.0", newerThan: "0.9.0"))
    #expect(isVersion("v1.0", newerThan: "0.9.9"))
    #expect(isVersion("1.0.1", newerThan: "1.0"))
    #expect(!isVersion("0.1.0", newerThan: "0.1.0"))
    #expect(!isVersion("1.0", newerThan: "1.0.0"))
    #expect(!isVersion("v0.1.0", newerThan: "0.1.0"))
    #expect(!isVersion("0.1.9", newerThan: "0.2.0"))
    #expect(!isVersion("garbage", newerThan: "0.1.0"))
    #expect(!isVersion("1.x", newerThan: "0.1.0"))
    #expect(!isVersion("", newerThan: "0.1.0"))
    #expect(!isVersion("1.0", newerThan: "nope"))
}
