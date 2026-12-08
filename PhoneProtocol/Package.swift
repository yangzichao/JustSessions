// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PhoneProtocol",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "JustSessionsPhoneProtocol", targets: ["JustSessionsPhoneProtocol"])],
    targets: [.target(name: "JustSessionsPhoneProtocol")]
)
