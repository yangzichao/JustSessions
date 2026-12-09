// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Appearance",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "JustSessionsAppearance", targets: ["JustSessionsAppearance"])],
    targets: [.target(name: "JustSessionsAppearance")]
)
