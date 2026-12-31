// swift-tools-version: 6.0
import PackageDescription

// A measuring program for MoneyCore, no part of the app: swift run -c release --package-path Packages/Speed
let package = Package(
    name: "Speed",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../MoneyCore")],
    targets: [.executableTarget(name: "Speed", dependencies: ["MoneyCore"])]
)
