import Foundation

struct SessionSearchSubcommand {
    private struct Found: Sendable {
        let session: CatalogedSession
        let match: SessionMessageMatch?
    }

    private enum Outcome: Sendable {
        case found(Found)
        case notFound
        case unreadable(CatalogedSession)
    }

    let catalog: SessionCatalog
    var cache = SessionMessageTextCache.standard

    func result(of request: SessionSearchRequest) async throws -> SessionCommandResult {
        let listing = try await catalog.listing(in: request.scope)
        let outcomes = await outcomes(of: request.query, in: listing.sessions.filter { !$0.isCurrent })
        let found = outcomes.compactMap { outcome -> Found? in
            if case .found(let found) = outcome { found } else { nil }
        }
        let failures =
            listing.failures
            + outcomes.compactMap { outcome in
                guard case .unreadable(let session) = outcome else { return nil }
                return "Couldn’t read the messages of \(session.conversation.sessionID)."
            }
        let listed = found.prefix(request.limit)
        let leftOutCount = found.count - listed.count
        if request.printsJSON {
            let document = SessionListDocument(
                sessions: listed.map { SessionRecord($0.session, match: $0.match) }, sessionsLeftOut: leftOutCount)
            return SessionCommandResult(output: try SessionCommandJSON.text(document), notes: failures)
        }
        guard !listed.isEmpty else {
            return SessionCommandResult(notes: failures + ["No session \(listing.place) holds “\(request.query.text)”."])
        }
        let lines = SessionLines(showsProject: listing.project == nil)
        return SessionCommandResult(
            output: SessionTextFence().around(listed.map { lines.lines(for: $0.session, match: $0.match) }.joined(separator: "\n")),
            notes: failures
                + ["Found “\(request.query.text)” in \(CountedNoun.phrase(count: found.count, singular: "session")) \(listing.place)."]
                + (leftOutCount > 0 ? ["Listed the latest \(listed.count). Use --limit for more."] : []))
    }

    private func outcomes(of query: SessionMessageQuery, in sessions: [CatalogedSession]) async -> [Outcome] {
        await withTaskGroup(of: (Int, Outcome).self) { group in
            var remaining = sessions.enumerated().makeIterator()
            func searchNext() {
                guard let (position, session) = remaining.next() else { return }
                group.addTask { (position, await outcome(of: query, in: session)) }
            }
            for _ in 0..<SessionMessageIndexer.concurrentReadCount { searchNext() }
            var outcomes = Array(repeating: Outcome.notFound, count: sessions.count)
            for await (position, outcome) in group {
                outcomes[position] = outcome
                searchNext()
            }
            return outcomes
        }
    }

    private func outcome(of query: SessionMessageQuery, in session: CatalogedSession) async -> Outcome {
        let conversation = session.conversation
        let text = await SessionMessageIndex.searchableText(
            of: conversation, fingerprint: SessionMessageTextFingerprint(conversation), cache: cache)
        if let match = text?.firstMatch(of: query) { return .found(Found(session: session, match: match)) }
        if TranscriptTextSearch.firstRange(of: query.text, in: session.title) != nil {
            return .found(Found(session: session, match: nil))
        }
        return text == nil ? .unreadable(session) : .notFound
    }
}
