import Testing

/// On a live SSH host the tabs of `TmuxHistoryTabFixture` share a tmux server, so also their session and what they copy.
struct OneTmuxHistoryTabAtATime: SuiteTrait, TestTrait, TestScoping {
    var isRecursive: Bool { true }

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        try await Self.turn.run(function)
    }

    private static let turn = TestTurn()
}

extension SuiteTrait where Self == OneTmuxHistoryTabAtATime {
    static var oneTmuxHistoryTabAtATime: Self { Self() }
}
