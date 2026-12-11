import Foundation

public enum ItemKind: Sendable { case app, file, folder }

public struct Item: Sendable {
    public let kind: ItemKind
    public let name: String
    public let url: URL
    public let key: [UInt8]

    public init(kind: ItemKind, name: String, url: URL) {
        self.kind = kind
        self.name = name
        self.url = url
        self.key = fold(name)
    }
}
