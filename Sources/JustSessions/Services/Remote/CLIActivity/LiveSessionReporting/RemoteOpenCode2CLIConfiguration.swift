import Foundation

/// The `OPENCODE_CLI_CONFIG_CONTENT` that loads `OpenCode2LiveSessionPlugin` on an SSH host, printed by `script`, which
/// the tab's tmux session writes beside the plugin and runs in `sh` as it starts OpenCode. On this Mac the app adds the
/// plugin to the user's own plugins (`OpenCode2CLIConfiguration`), but a host may have nothing that reads `cli.json`,
/// which may hold comments. So a host whose `cli.json` names any `plugins`, or whose environment already sets the
/// variable, keeps its own configuration, and the plugin doesn't load there.
enum RemoteOpenCode2CLIConfiguration {
    static let scriptFileName = "cli-configuration.sh"

    static let script = """
        if [ -n "${\(OpenCode2CLIConfiguration.contentVariable)-}" ]; then
          printf '%s' "$\(OpenCode2CLIConfiguration.contentVariable)"
        elif ! grep -qs '"plugins"' "${OPENCODE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode}/\(OpenCode2CLIConfiguration.fileName)"; then
          printf '{"plugins":["%s"]}' "${0%/*}/\(OpenCode2LiveSessionPlugin.directoryName)"
        fi

        """
}
