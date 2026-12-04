import Foundation
import Testing

@testable import JustSessions

struct OpenCode2CLIConfigurationTests {
    private static let plugin = URL(
        fileURLWithPath: "/Users/me/Library/Application Support/JustSessions/opencode/justsessions-live-session")

    @Test func withoutAConfigurationOfItsOwnOpenCodeLoadsOnlyTheAppsPlugin() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }

        let content = OpenCode2CLIConfiguration.content(loadingPluginIn: Self.plugin, environment: [:], homeDirectory: home.path)

        #expect(try Self.object(content) as NSDictionary == ["plugins": [Self.plugin.path]])
    }

    @Test func theUsersOwnPluginsInCLIJSONLoadFirst() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        try Self.writeCLIJSON(
            """
            {
              // Mine, in order.
              "plugins": ["acme-tools", { "package": "@me/board", "options": { "wide": true } }, "-opencode.tips",],
              "theme": { "name": "nord" },
            }
            """, in: home.appendingPathComponent(".config/opencode"))

        let content = OpenCode2CLIConfiguration.content(loadingPluginIn: Self.plugin, environment: [:], homeDirectory: home.path)

        let expected: NSDictionary = [
            "plugins": ["acme-tools", ["package": "@me/board", "options": ["wide": true]], "-opencode.tips", Self.plugin.path]
        ]
        #expect(try Self.object(content) as NSDictionary == expected)
    }

    @Test func followsOpenCodesConfigurationFolder() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        try Self.writeCLIJSON(#"{"plugins":["from-config-dir"]}"#, in: home.appendingPathComponent("config-dir"))
        try Self.writeCLIJSON(#"{"plugins":["from-xdg"]}"#, in: home.appendingPathComponent("xdg/opencode"))

        let fromConfigDirectory = OpenCode2CLIConfiguration.content(
            loadingPluginIn: Self.plugin,
            environment: [
                "OPENCODE_CONFIG_DIR": home.appendingPathComponent("config-dir").path,
                "XDG_CONFIG_HOME": home.appendingPathComponent("xdg").path,
            ],
            homeDirectory: home.path
        )
        let fromXDG = OpenCode2CLIConfiguration.content(
            loadingPluginIn: Self.plugin, environment: ["XDG_CONFIG_HOME": home.appendingPathComponent("xdg").path],
            homeDirectory: home.path
        )

        #expect(try Self.object(fromConfigDirectory)["plugins"] as? [String] == ["from-config-dir", Self.plugin.path])
        #expect(try Self.object(fromXDG)["plugins"] as? [String] == ["from-xdg", Self.plugin.path])
    }

    /// OpenCode lays the variable over `cli.json`, its arrays replacing the file's.
    @Test func theUsersOwnContentKeepsItsSettingsAndItsPluginsWinOverTheFiles() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        try Self.writeCLIJSON(#"{"plugins":["from-file"]}"#, in: home.appendingPathComponent(".config/opencode"))

        let withPlugins = OpenCode2CLIConfiguration.content(
            loadingPluginIn: Self.plugin,
            environment: ["OPENCODE_CLI_CONFIG_CONTENT": #"{"plugins":["from-variable"],"leader":{"timeout":900}}"#],
            homeDirectory: home.path
        )
        let withoutPlugins = OpenCode2CLIConfiguration.content(
            loadingPluginIn: Self.plugin, environment: ["OPENCODE_CLI_CONFIG_CONTENT": #"{"leader":{"timeout":900}}"#],
            homeDirectory: home.path
        )

        #expect(
            try Self.object(withPlugins) as NSDictionary == ["plugins": ["from-variable", Self.plugin.path], "leader": ["timeout": 900]])
        #expect(
            try Self.object(withoutPlugins) as NSDictionary == ["plugins": ["from-file", Self.plugin.path], "leader": ["timeout": 900]])
    }

    @Test func listsTheAppsPluginOnce() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        try Self.writeCLIJSON(#"{"plugins":["\#(Self.plugin.path)"]}"#, in: home.appendingPathComponent(".config/opencode"))

        let content = OpenCode2CLIConfiguration.content(loadingPluginIn: Self.plugin, environment: [:], homeDirectory: home.path)

        #expect(try Self.object(content)["plugins"] as? [String] == [Self.plugin.path])
    }

    @Test(
        arguments: [
            (#"{"plugins": ["#, nil),
            (#"{"plugins": "acme-tools"}"#, nil),
            (nil, #"{"plugins": "#),
            (nil, #"["acme-tools"]"#),
        ] as [(String?, String?)])
    func aConfigurationItCantReadStaysAsItIs(cliJSON: String?, variable: String?) throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        if let cliJSON { try Self.writeCLIJSON(cliJSON, in: home.appendingPathComponent(".config/opencode")) }

        let content = OpenCode2CLIConfiguration.content(
            loadingPluginIn: Self.plugin, environment: variable.map { ["OPENCODE_CLI_CONFIG_CONTENT": $0] } ?? [:], homeDirectory: home.path
        )

        #expect(content == nil)
    }

    /// OpenCode would read such a folder from wherever it starts.
    @Test func aRelativeConfigurationFolderStaysAsItIs() {
        for environment in [["OPENCODE_CONFIG_DIR": "config"], ["OPENCODE_CONFIG_DIR": ""], ["XDG_CONFIG_HOME": ".config"]] {
            #expect(
                OpenCode2CLIConfiguration.content(loadingPluginIn: Self.plugin, environment: environment, homeDirectory: "/Users/me") == nil
            )
        }
    }

    private static func writeCLIJSON(_ text: String, in folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try text.write(to: folder.appendingPathComponent("cli.json"), atomically: true, encoding: .utf8)
    }

    private static func object(_ content: String?) throws -> [String: Any] {
        let content = try #require(content)
        return try #require(try JSONSerialization.jsonObject(with: Data(content.utf8)) as? [String: Any])
    }
}
