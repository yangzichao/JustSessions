import Foundation
import Testing

@testable import JustSessions

@Suite(.oneTmuxSandboxAtATime)
struct RemoteTmuxHistoryKeysFileTests {
    private static let largestTmuxMessage = 16384

    /// An older tmux can't pass on the key that `Any` gets, so it keeps its own bindings.
    @Test(arguments: [
        ("tmux 1.8", false), ("tmux 2.6", false), ("tmux 3.0a", false), ("tmux 3.2a", false), ("tmux 3.3", false),
        ("tmux 3.3a", false), ("tmux 3.4", true), ("tmux 3.5a", true), ("tmux 3.8", true), ("tmux 3.10", true),
        ("tmux next-3.9", true), ("tmux 4.0", true),
    ])
    func theTabsKeysGoToTmux34AndLater(version: String, readsTheKeys: Bool) throws {
        let sandbox = try TmuxSandbox(tmuxDirectory: nil)
        defer { sandbox.tearDown() }
        try addFakeTmux(version: version, to: sandbox)

        _ = sandbox.run(attachCommand)

        let keysFile = sandbox.root.appendingPathComponent(RemoteTmuxAttachScript.historyKeysFile)
        #expect(try newSessionArguments(in: sandbox).hasSuffix("\n;\nsource-file\n\(keysFile.path)\n") == readsTheKeys)
        #expect(
            (try? String(contentsOf: keysFile, encoding: .utf8)) == (readsTheKeys ? RemoteTmuxHistoryKeys.configuration + "\n" : nil))
    }

    @Test func aHomeFolderThatCantBeWrittenToOpensTheTabWithoutTheKeys() throws {
        let sandbox = try TmuxSandbox(tmuxDirectory: nil)
        defer { sandbox.tearDown() }
        try addFakeTmux(version: "tmux 3.4", to: sandbox)
        try "not a folder".write(to: sandbox.root.appendingPathComponent(".cache"), atomically: true, encoding: .utf8)

        let output = sandbox.run(attachCommand + " 2>&1")

        #expect(output == "\u{1B}]7727;justsessions-tmux-reads-encoded-esc\u{07}")
        #expect(try newSessionArguments(in: sandbox).hasPrefix("new-session\n"))
        #expect(try !newSessionArguments(in: sandbox).contains("source-file"))
    }

    @Test(arguments: ConversationProvider.allCases)
    func everyCLIsCommandFitsInAMessageToTmux(provider: ConversationProvider) throws {
        let sandbox = try TmuxSandbox(tmuxDirectory: nil)
        defer { sandbox.tearDown() }
        try addFakeTmux(version: "tmux 3.8", to: sandbox)

        _ = sandbox.run(
            RemoteCLICommandBuilder.remoteCommand(
                provider: provider, projectPath: sandbox.project.path, arguments: ["--resume", UUID().uuidString],
                tmuxSessionName: TmuxSessionName.unique(for: provider)))

        #expect(try newSessionArguments(in: sandbox).utf8.count < Self.largestTmuxMessage)
    }

    private var attachCommand: String {
        RemoteTmuxAttachScript.command(
            sessionName: "justsessions-claude-new-1a2b3c4d", paneCommand: "exec claude", sessionOptions: ["set-option status off"])
    }

    private func addFakeTmux(version: String, to sandbox: TmuxSandbox) throws {
        try sandbox.addProgram(
            named: "tmux",
            script: """
                case $1 in
                -V) echo '\(version)' ;;
                new-session) printf '%s\\n' "$@" > "$HOME/new-session.arguments" ;;
                *) exit 1 ;;
                esac
                """)
    }

    private func newSessionArguments(in sandbox: TmuxSandbox) throws -> String {
        try String(contentsOf: sandbox.root.appendingPathComponent("new-session.arguments"), encoding: .utf8)
    }
}
