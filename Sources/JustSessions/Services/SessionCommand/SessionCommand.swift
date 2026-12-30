import Foundation

enum SessionCommand {
    static let name = "justsessions"
    static let executableVariable = "JUSTSESSIONS_CLI"

    static var packagedExecutablePath: String? {
        Bundle.main.bundleURL.pathExtension == "app" ? Bundle.main.executablePath : nil
    }

    private static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "development build"
    }

    static func runAndExitIfAsked(arguments: [String] = CommandLine.arguments) {
        guard let words = words(in: arguments) else { return }
        LinkedExecutable.restartFromItsAppIfNeeded(arguments: arguments)
        AppLocalization.useEnglishInThisProcess()
        Task.detached {
            let result = await result(of: words)
            result.write()
            exit(result.exitStatus.rawValue)
        }
        dispatchMain()
    }

    static func words(in arguments: [String]) -> [String]? {
        let words = Array(arguments.dropFirst())
        let isStartedByItsOwnName = arguments.first.map { ($0 as NSString).lastPathComponent == name } ?? false
        guard isStartedByItsOwnName || words.first.map(startsACommand) ?? false else { return nil }
        return words
    }

    private static func startsACommand(_ word: String) -> Bool {
        !word.hasPrefix("-") || SessionCommandParser.helpWords.contains(word) || SessionCommandParser.versionWords.contains(word)
    }

    static func result(of words: [String], catalog: @autoclosure () -> SessionCatalog = SessionCatalog()) async -> SessionCommandResult {
        do {
            switch try SessionCommandParser.request(from: words) {
            case .help: return SessionCommandResult(output: SessionCommandHelp.text)
            case .version: return SessionCommandResult(output: "\(name) \(appVersion)")
            case .listSessions(let request): return try await SessionListSubcommand(catalog: catalog()).result(of: request)
            case .readSession(let request): return try await SessionReadSubcommand(catalog: catalog()).result(of: request)
            case .searchSessions(let request): return try await SessionSearchSubcommand(catalog: catalog()).result(of: request)
            }
        } catch let error as SessionCommandUsageError {
            return SessionCommandResult(notes: [error.message, "Run \(name) --help for the options."], exitStatus: .wrongUsage)
        } catch {
            return SessionCommandResult(notes: [error.localizedDescription], exitStatus: .failed)
        }
    }
}
