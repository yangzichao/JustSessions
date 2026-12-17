import Foundation
import os

struct CodexSessionSummaries {
    struct Summary: Sendable {
        let file: URL
        let head: CodexRolloutHead
        let title: String
        let model: SessionModel?
    }

    private static let heads = SessionFileSummaryCache<CodexRolloutHead>(
        persistenceFile: SessionSummaryCacheLocation.file(named: "codex-heads", summaryLayoutVersion: 3))
    private static let firstUserPrompts = SessionFileSummaryCache<String>(
        persistenceFile: SessionSummaryCacheLocation.file(named: "codex-prompts", summaryLayoutVersion: 2))
    private static let models = SessionFileSummaryCache<SessionModel>(
        persistenceFile: SessionSummaryCacheLocation.file(named: "codex-models", summaryLayoutVersion: 2))

    private let rollouts: CodexRolloutDirectory
    private let summaries: [Summary]

    init(of rollouts: CodexRolloutDirectory, index: CodexSessionIndex, cancellation: ConversationDiscoveryCancellation) {
        let files = rollouts.sessionFiles
        let found = OSAllocatedUnfairLock<[Summary?]>(initialState: Array(repeating: nil, count: files.count))
        DispatchQueue.concurrentPerform(iterations: files.count) { position in
            guard !cancellation.isCancelled else { return }
            let summary = autoreleasepool { Self.summary(of: files[position], in: rollouts, index: index) }
            found.withLock { $0[position] = summary }
        }
        self.rollouts = rollouts
        summaries = found.withLock { $0 }.compactMap { $0 }
    }

    /// Reverting a thread leaves its earlier rollouts where they are and goes on in a new one.
    var currentRolloutOfEachThread: [Summary] {
        var positionsByThreadID: [String: Int] = [:]
        var current: [Summary] = []
        for summary in summaries {
            let threadID = summary.head.sessionID.lowercased()
            if let position = positionsByThreadID[threadID] {
                if Self.isLater(summary.file, than: current[position].file) { current[position] = summary }
            } else {
                positionsByThreadID[threadID] = current.count
                current.append(summary)
            }
        }
        return current
    }

    func forgetMissingFiles() {
        Self.heads.forgetFiles(in: rollouts.sessionsDirectory, except: rollouts.sessionFiles)
        Self.firstUserPrompts.forgetFiles(in: rollouts.sessionsDirectory, except: rollouts.sessionFiles)
        Self.models.forgetFiles(in: rollouts.sessionsDirectory, except: rollouts.sessionFiles)
    }

    private static func summary(of file: URL, in rollouts: CodexRolloutDirectory, index: CodexSessionIndex) -> Summary? {
        guard let head = heads.summary(of: file, read: CodexRolloutHead.init(file:)) else { return nil }
        let title = ConversationMetadata.cleanTitle(
            index.entry(forSessionID: head.sessionID)?.threadName
                ?? head.spawnedAgentTitle
                ?? firstUserPrompts.summary(of: file) {
                    CodexFirstUserPrompt.find(
                        in: $0, ofThread: head.sessionID,
                        continuing: CodexRolloutLineage.ancestors(before: head.historyBase, in: rollouts))
                },
            fallback: ConversationMetadata.untitledConversationTitle
        )
        let model = models.summary(of: file) {
            CodexRolloutModel.latest(in: $0, continuing: CodexRolloutLineage.ancestors(before: head.historyBase, in: rollouts))
        }
        return Summary(file: file, head: head, title: title, model: model)
    }

    /// Rollout ids are UUIDv7, whose text sorts by when they were made.
    private static func isLater(_ file: URL, than other: URL) -> Bool {
        func order(of file: URL) -> (Int, String) {
            guard let name = CodexRolloutFileName(file.lastPathComponent) else { return (-1, file.lastPathComponent) }
            return (name.isOfRevertedThread ? 1 : 0, name.rolloutID.lowercased())
        }
        return order(of: file) > order(of: other)
    }
}
