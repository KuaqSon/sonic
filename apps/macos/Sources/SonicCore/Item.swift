import Foundation

public enum ItemKind: Sendable { case app, file, folder }

public struct Item: Sendable {
    public let kind: ItemKind
    public let name: String
    public let url: URL
    public let key: [UInt8]
    /// Folded second name the item also answers to (an app's bundle file name when its display name differs).
    public let aliasKey: [UInt8]?

    public init(kind: ItemKind, name: String, url: URL, alias: String? = nil) {
        // Names read from disk are bridged NSStrings; comparing those is ~60x slower than native strings.
        var name = name
        name.makeContiguousUTF8()
        self.kind = kind
        self.name = name
        self.url = url
        self.key = fold(name)
        let aliasKey = alias.map(fold)
        self.aliasKey = aliasKey == key ? nil : aliasKey
    }
}
