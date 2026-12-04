import Foundation
import Testing

@testable import JustSessions

@Suite(.oneTmuxSandboxAtATime)
struct RemoteOpenCode2CLIConfigurationTests {
    @Test func loadsThePluginBesideTheScriptWhereTheHostNamesNoPlugins() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        let folder = try Self.writeScript(in: home)
        try Self.writeCLIJSON(#"{ "theme": { "name": "nord" } }"#, in: home.appendingPathComponent(".config/opencode"))

        let printed = Self.run(in: folder, environment: ["HOME": home.path])

        #expect(printed == #"{"plugins":["\#(folder.appendingPathComponent(OpenCode2LiveSessionPlugin.directoryName).path)"]}"#)
    }

    @Test func aHostThatNamesPluginsOrSetsTheVariableKeepsItsOwn() throws {
        let home = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: home) }
        let folder = try Self.writeScript(in: home)
        try Self.writeCLIJSON(#"{ "plugins": ["acme-tools"] }"#, in: home.appendingPathComponent("config-dir"))
        try Self.writeCLIJSON(#"{ "plugins": ["acme-tools"] }"#, in: home.appendingPathComponent("xdg/opencode"))

        #expect(
            Self.run(in: folder, environment: ["HOME": home.path, "OPENCODE_CONFIG_DIR": home.appendingPathComponent("config-dir").path])
                == "")
        #expect(Self.run(in: folder, environment: ["HOME": home.path, "XDG_CONFIG_HOME": home.appendingPathComponent("xdg").path]) == "")
        #expect(
            Self.run(in: folder, environment: ["HOME": home.path, "OPENCODE_CLI_CONFIG_CONTENT": #"{"plugins":["mine"]}"#])
                == #"{"plugins":["mine"]}"#)
    }

    private static func writeScript(in home: URL) throws -> URL {
        let folder = home.appendingPathComponent(RemoteLiveSessionReporting.folder).appendingPathComponent("opencode")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try RemoteOpenCode2CLIConfiguration.script.write(
            to: folder.appendingPathComponent(RemoteOpenCode2CLIConfiguration.scriptFileName), atomically: true, encoding: .utf8)
        return folder
    }

    private static func writeCLIJSON(_ text: String, in folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try text.write(to: folder.appendingPathComponent("cli.json"), atomically: true, encoding: .utf8)
    }

    private static func run(in folder: URL, environment: [String: String]) -> String? {
        BoundedProcessRunner.output(
            ofExecutable: "/bin/sh",
            arguments: [folder.appendingPathComponent(RemoteOpenCode2CLIConfiguration.scriptFileName).path],
            environment: environment.merging(["PATH": "/usr/bin:/bin"]) { $1 },
            timeout: 10
        )
    }
}
