// swift-tools-version: 6.0
import PackageDescription

// The demo's own core files, compiled as they are: Sources/ButceYatirim is a symbolic link to
// demo/ios/ButceYatirim/Cekirdek. Nothing in demo/ is copied or edited.
let package = Package(
    name: "DemoDefects",
    platforms: [.iOS(.v17), .macOS(.v14)],
    dependencies: [.package(path: "../MoneyCore")],
    targets: [
        .target(name: "ButceYatirim", swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "DemoDefectsTests", dependencies: ["ButceYatirim", "MoneyCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
