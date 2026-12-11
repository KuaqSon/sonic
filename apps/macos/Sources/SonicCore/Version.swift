/// True when version `a` is strictly newer than `b`, comparing dot-separated numbers
/// (a leading `v` is ignored, missing components count as 0). Anything unparseable → false.
public func isVersion(_ a: String, newerThan b: String) -> Bool {
    func parts(_ s: String) -> [UInt]? {
        let trimmed = s.hasPrefix("v") || s.hasPrefix("V") ? s.dropFirst() : Substring(s)
        let fields = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = fields.compactMap { UInt($0) }
        return numbers.count == fields.count ? numbers : nil
    }
    guard var x = parts(a), var y = parts(b) else { return false }
    let count = max(x.count, y.count)
    x += Array(repeating: 0, count: count - x.count)
    y += Array(repeating: 0, count: count - y.count)
    return y.lexicographicallyPrecedes(x)
}
