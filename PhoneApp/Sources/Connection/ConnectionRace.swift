import Foundation

protocol DecisiveConnectionError: Error {}

enum ConnectionRace {
    enum RaceError: Error, Equatable {
        case noCandidates
        case allCandidatesFailed
    }

    private enum AttemptOutcome<Candidate: Sendable, Value: Sendable>: Sendable {
        case succeeded(Candidate, Value)
        case decisivelyFailed(any DecisiveConnectionError)
        case failed
    }

    static func firstSuccess<Candidate: Sendable, Value: Sendable>(
        among candidates: [Candidate], stagger: Duration, attempt: @escaping @Sendable (Candidate) async throws -> Value,
        discardLateWinner: @escaping @Sendable (Value) -> Void
    ) async throws -> (candidate: Candidate, value: Value) {
        guard !candidates.isEmpty else { throw RaceError.noCandidates }
        let result = await withTaskGroup(of: AttemptOutcome<Candidate, Value>.self) {
            group -> Result<(candidate: Candidate, value: Value), any Error> in
            for (index, candidate) in candidates.enumerated() {
                group.addTask {
                    do {
                        try await Task.sleep(for: stagger * index)
                        return .succeeded(candidate, try await attempt(candidate))
                    } catch let error as any DecisiveConnectionError {
                        return .decisivelyFailed(error)
                    } catch {
                        return .failed
                    }
                }
            }
            var winner: (candidate: Candidate, value: Value)?
            var decisiveError: (any DecisiveConnectionError)?
            for await outcome in group {
                switch outcome {
                case .succeeded(let candidate, let value):
                    if winner == nil, decisiveError == nil {
                        winner = (candidate, value)
                        group.cancelAll()
                    } else {
                        discardLateWinner(value)
                    }
                case .decisivelyFailed(let error):
                    if winner == nil, decisiveError == nil {
                        decisiveError = error
                        group.cancelAll()
                    }
                case .failed:
                    break
                }
            }
            if let winner { return .success(winner) }
            if let decisiveError { return .failure(decisiveError) }
            if Task.isCancelled { return .failure(CancellationError()) }
            return .failure(RaceError.allCandidatesFailed)
        }
        return try result.get()
    }
}
