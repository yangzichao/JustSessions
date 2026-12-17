import Testing

@testable import JustSessions

enum CodexSessionShape: String, CaseIterable, CustomTestStringConvertible {
    case plain
    case compressed
    case fork
    case compressedFork
    case forkOfCompressed
    case compressedForkOfCompressed
    case forkOfArchived
    case forkOfFork
    case compressedForkOfCompressedFork
    case reverted
    case compressedReverted
    case forkOfReverted

    static let firstPrompt = "Plan the parser rewrite"
    static let firstPromptAfterTheFork = "Write the lexer first"
    static let model = SessionModel(id: "gpt-6-nova", effort: "low")
    static let textBeforeTheFork = "Parser plan: 先写 lexer"
    static let textAfterTheFork = "The lexer is written"
    static let textLeftBehind = "Left behind"
    static let contents: [TranscriptEntry.Content] = [
        .userMessage(firstPrompt),
        .assistantMessage(textBeforeTheFork + " ✅"),
        .userMessage("What is in this screenshot?"),
        .userImage(SampleTranscriptImage.image),
        .assistantMessage("A red rectangle."),
        .userMessage(firstPromptAfterTheFork),
        .toolCalls(["shell · bash -lc swift build", "shell · bash -lc swift test"]),
        .assistantMessage(textAfterTheFork + "."),
    ]

    private static let before: [CodexThreadLine] = [
        .model("gpt-6-astra", effort: "high"), .user(firstPrompt), .assistant(textBeforeTheFork + " ✅"),
        .userWithImage("What is in this screenshot?"), .assistant("A red rectangle."),
    ]
    private static let after: [CodexThreadLine] = [
        .model("gpt-6-nova", effort: "low"), .event("task_started"), .user(firstPromptAfterTheFork), .toolCall("swift build"),
        .toolCall("swift test"), .assistant(textAfterTheFork + "."), .event("task_complete"),
    ]
    private static let leftBehind: [CodexThreadLine] = [
        .model("gpt-6-left-behind", effort: "high"), .user(textLeftBehind + " question"), .assistant(textLeftBehind + " answer"),
    ]
    private static let lineCountBefore = 1 + before.count

    var testDescription: String { rawValue }

    /// A fork goes by what was asked in it, to tell it from its parent. A reverted thread is still the same one.
    var title: String {
        switch self {
        case .plain, .compressed, .reverted, .compressedReverted: Self.firstPrompt
        case .fork, .compressedFork, .forkOfCompressed, .compressedForkOfCompressed, .forkOfArchived, .forkOfFork,
            .compressedForkOfCompressedFork, .forkOfReverted:
            Self.firstPromptAfterTheFork
        }
    }

    /// An SSH host's archived rollouts aren't copied.
    static let shapesAnSSHHostsCopyHolds = allCases.filter { $0 != .forkOfArchived }

    func save(in home: CodexThreadHome) throws -> CodexThreadHome.Rollout {
        switch self {
        case .plain:
            return try home.startThread(Self.before + Self.after)
        case .compressed:
            return try home.compress(home.startThread(Self.before + Self.after))
        case .fork:
            return try Self.fork(of: home.startThread(Self.before + Self.leftBehind), in: home)
        case .compressedFork:
            return try home.compress(Self.fork(of: home.startThread(Self.before + Self.leftBehind), in: home))
        case .forkOfCompressed:
            return try Self.fork(of: home.compress(home.startThread(Self.before + Self.leftBehind)), in: home)
        case .compressedForkOfCompressed:
            return try home.compress(Self.fork(of: home.compress(home.startThread(Self.before + Self.leftBehind)), in: home))
        case .forkOfArchived:
            return try Self.fork(of: home.archive(home.startThread(Self.before + Self.leftBehind)), in: home)
        case .forkOfFork:
            return try Self.forkOfFork(in: home) { $0 }
        case .compressedForkOfCompressedFork:
            return try home.compress(Self.forkOfFork(in: home, savingEach: home.compress))
        case .reverted:
            return try home.revert(home.startThread(Self.before + Self.leftBehind), to: Self.lineCountBefore, then: Self.after)
        case .compressedReverted:
            let original = try home.startThread(Self.before + Self.leftBehind)
            let reverted = try home.revert(original, to: Self.lineCountBefore, then: Self.after)
            _ = try home.compress(original)
            return try home.compress(reverted)
        case .forkOfReverted:
            let original = try home.startThread(Array(Self.before.prefix(3)) + Self.leftBehind)
            let reverted = try home.revert(original, to: 4, then: Array(Self.before.dropFirst(3)) + Self.leftBehind)
            return try home.fork(reverted, after: 1 + Self.before.count - 3, then: Self.after)
        }
    }

    private static func fork(of parent: CodexThreadHome.Rollout, in home: CodexThreadHome) throws -> CodexThreadHome.Rollout {
        try home.fork(parent, after: lineCountBefore, then: after)
    }

    private static func forkOfFork(
        in home: CodexThreadHome, savingEach save: (CodexThreadHome.Rollout) throws -> CodexThreadHome.Rollout
    ) throws -> CodexThreadHome.Rollout {
        let first = try save(home.startThread(Array(before.prefix(3)) + leftBehind))
        let second = try save(home.fork(first, after: 4, then: Array(before.dropFirst(3)) + leftBehind))
        return try home.fork(second, after: 1 + before.count - 3, then: after)
    }
}
