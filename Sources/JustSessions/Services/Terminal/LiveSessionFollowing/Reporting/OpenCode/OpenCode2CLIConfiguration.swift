import Foundation

/// The `OPENCODE_CLI_CONFIG_CONTENT` that loads `OpenCode2LiveSessionPlugin` on this Mac. OpenCode 2 reads `cli.json` in
/// its configuration folder, `OPENCODE_CONFIG_DIR` or else `opencode` in `$XDG_CONFIG_HOME` (`~/.config`), and lays
/// that variable's JSON over it, an array in the variable replacing the file's (checked in 2.4.4's source). So the
/// content keeps the user's own plugins ahead of the app's: those of their own `OPENCODE_CLI_CONFIG_CONTENT`, or else
/// those of `cli.json`. Both may hold comments and trailing commas. When either can't be read, or the folder is
/// relative to where OpenCode starts, there is no content, and the user's own configuration stays as it is.
enum OpenCode2CLIConfiguration {
    static let contentVariable = "OPENCODE_CLI_CONFIG_CONTENT"
    static let fileName = "cli.json"
    private static let pluginsKey = "plugins"

    static func content(
        loadingPluginIn pluginDirectory: URL,
        environment: [String: String],
        homeDirectory: String
    ) -> String? {
        guard var configuration = usersOwnContent(in: environment),
            var plugins = configuration[pluginsKey].map({ $0 as? [Any] }) ?? usersOwnFilePlugins(environment, homeDirectory)
        else { return nil }
        if !plugins.contains(where: { $0 as? String == pluginDirectory.path }) {
            plugins.append(pluginDirectory.path)
        }
        configuration[pluginsKey] = plugins
        guard
            let data = try? JSONSerialization.data(withJSONObject: configuration, options: [.sortedKeys, .withoutEscapingSlashes])
        else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    private static func configurationFolder(environment: [String: String], homeDirectory: String) -> String? {
        if let folder = environment["OPENCODE_CONFIG_DIR"] {
            return folder.hasPrefix("/") ? folder : nil
        }
        let configHome = environment["XDG_CONFIG_HOME"].flatMap { $0.isEmpty ? nil : $0 } ?? homeDirectory + "/.config"
        return configHome.hasPrefix("/") ? configHome + "/opencode" : nil
    }

    private static func usersOwnContent(in environment: [String: String]) -> [String: Any]? {
        guard let content = environment[contentVariable], !content.isEmpty else { return [:] }
        return jsonObject(Data(content.utf8))
    }

    private static func usersOwnFilePlugins(_ environment: [String: String], _ homeDirectory: String) -> [Any]? {
        guard let folder = configurationFolder(environment: environment, homeDirectory: homeDirectory) else { return nil }
        let file = URL(fileURLWithPath: folder).appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        guard let data = try? Data(contentsOf: file), let configuration = jsonObject(data) else { return nil }
        return configuration[pluginsKey].map { $0 as? [Any] } ?? []
    }

    private static func jsonObject(_ data: Data) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: data, options: [.json5Allowed])) as? [String: Any]
    }
}
