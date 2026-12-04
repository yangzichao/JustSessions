import Testing

/// Mouse drags sent to two windows at once break each other's SwiftUI drags: run beside the Files panel's header drags,
/// the tab bar's drag tests failed five runs out of five. Tests that send mouse drags to a window take turns.
struct OneSyntheticMouseDragAtATime: SuiteTrait, TestTrait, TestScoping {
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

extension SuiteTrait where Self == OneSyntheticMouseDragAtATime {
    static var oneSyntheticMouseDragAtATime: Self { Self() }
}
