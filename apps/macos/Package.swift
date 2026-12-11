// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Sonic",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "SonicCore"),
        .executableTarget(name: "Sonic", dependencies: ["SonicCore"]),
        .testTarget(name: "SonicCoreTests", dependencies: ["SonicCore"]),
    ],
    swiftLanguageModes: [.v6]
)
