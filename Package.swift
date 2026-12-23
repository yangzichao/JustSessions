// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "JustSessions",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "JustSessions", targets: ["JustSessions"])],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle.git", exact: "2.10.0"),
        // SwiftTerm 1.20.0 plus `minimumContrastRatio`, cells sized by the character W, and Option-Left and Option-Right
        // kept as Esc b and Esc f; see docs/development/build-and-release.md#swiftterm-fork.
        .package(url: "https://github.com/yangzichao/SwiftTerm.git", exact: "1.20.0-justsessions.3"),
        // Ghostty's terminal as a prebuilt library and an AppKit view, plus its search counts and a Paste the app can
        // override; see docs/development/build-and-release.md#libghostty.
        .package(url: "https://github.com/yangzichao/libghostty-spm.git", exact: "2.2.2026100901-justsessions.2"),
        .package(url: "https://github.com/cucumberswift/CucumberSwift.git", exact: "6.3.0"),
        .package(url: "https://github.com/facebook/zstd.git", exact: "1.5.7"),
        .package(url: "https://github.com/ibireme/yyjson.git", exact: "0.13.0"),
        .package(url: "https://github.com/yangzichao/swift-syntax-tint.git", exact: "0.2.0"),
        .package(path: "PhoneProtocol"),
        .package(path: "Appearance"),
    ],
    targets: [
        .executableTarget(
            name: "JustSessions",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle"),
                .product(name: "SwiftTerm", package: "SwiftTerm"),
                .product(name: "GhosttyTerminal", package: "libghostty-spm"),
                .product(name: "SyntaxTint", package: "swift-syntax-tint"),
                .product(name: "JustSessionsPhoneProtocol", package: "PhoneProtocol"),
                .product(name: "JustSessionsAppearance", package: "Appearance"),
                .product(name: "libzstd", package: "zstd"),
                .product(name: "yyjson", package: "yyjson"),
            ],
            // `Resources/Guides` links to `docs/guides`. The native build system, which the release workflow's tests
            // use, would `.copy` the link itself, leading nowhere in the bundle; `.process` copies the guides, to the
            // bundle's top level, with either build system.
            resources: [
                .process("Resources/Localization"), .copy("Resources/ReleaseNotes"), .copy("Resources/Fonts"), .process("Resources/Guides"),
            ],
            linkerSettings: [.linkedLibrary("sqlite3"), .linkedLibrary("z")]
        ),
        .testTarget(
            name: "JustSessionsTests",
            dependencies: [
                "JustSessions",
                .product(name: "CucumberSwift", package: "CucumberSwift"),
                .product(name: "SyntaxTint", package: "swift-syntax-tint"),
                .product(name: "JustSessionsPhoneProtocol", package: "PhoneProtocol"),
                .product(name: "JustSessionsAppearance", package: "Appearance"),
                .product(name: "libzstd", package: "zstd"),
            ],
            // CucumberSwift reads the Gherkin features from a resource folder that must be named Features.
            resources: [.copy("Gherkin/Features")]
        ),
    ]
)
