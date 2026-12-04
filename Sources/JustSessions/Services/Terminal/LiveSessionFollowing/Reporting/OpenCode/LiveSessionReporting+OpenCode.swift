import Foundation

extension LiveSessionReporting {
    /// An OpenCode tab carries both plugins, as the app doesn't know which OpenCode the tab starts: 1.x reads
    /// `OPENCODE_TUI_CONFIG` and not `OPENCODE_CLI_CONFIG_CONTENT`, and 2.x the other way round (checked in the 1.18.35
    /// and 2.4.4 binaries).
    func openCodeLaunchEnvironment(from environment: [String: String]) -> [String: String] {
        var additions: [String: String] = [:]
        if environment[OpenCodeLiveSessionPlugin.tuiConfigurationVariable] == nil,
            let tuiConfigurationFile = writeOpenCode1Plugin()
        {
            additions[OpenCodeLiveSessionPlugin.tuiConfigurationVariable] = tuiConfigurationFile.path
        }
        if let cliConfiguration = writeOpenCode2Plugin(environment: environment) {
            additions[OpenCode2CLIConfiguration.contentVariable] = cliConfiguration
        }
        return additions
    }

    private func writeOpenCode1Plugin() -> URL? {
        let pluginFile = directory.appendingPathComponent("opencode/\(OpenCodeLiveSessionPlugin.fileName)")
        let tuiConfigurationFile = directory.appendingPathComponent("opencode/tui.json")
        guard Self.write(OpenCodeLiveSessionPlugin.source, to: pluginFile),
            let tuiConfiguration = OpenCodeLiveSessionPlugin.tuiConfiguration(loading: pluginFile),
            Self.write(tuiConfiguration, to: tuiConfigurationFile)
        else { return nil }
        return tuiConfigurationFile
    }

    private func writeOpenCode2Plugin(environment: [String: String]) -> String? {
        let pluginDirectory = directory.appendingPathComponent("opencode/\(OpenCode2LiveSessionPlugin.directoryName)", isDirectory: true)
        guard
            let cliConfiguration = OpenCode2CLIConfiguration.content(
                loadingPluginIn: pluginDirectory, environment: environment, homeDirectory: environment["HOME"] ?? NSHomeDirectory()
            ),
            Self.write(
                OpenCode2LiveSessionPlugin.source, to: pluginDirectory.appendingPathComponent(OpenCode2LiveSessionPlugin.entryFileName))
        else { return nil }
        return cliConfiguration
    }
}
