struct SessionListSubcommand {
    let catalog: SessionCatalog

    func result(of request: SessionListRequest) async throws -> SessionCommandResult {
        let listing = try await catalog.listing(in: request.scope)
        guard !request.onlyRunning || listing.knowsWhatRuns else {
            return SessionCommandResult(
                notes: ["Couldn’t ask tmux what runs. A sandbox around this command can keep it out."], exitStatus: .failed)
        }
        let sessions = listing.sessions.filter { !request.onlyRunning || $0.isRunning == true }
        let listed = sessions.prefix(request.limit)
        let leftOutCount = sessions.count - listed.count
        if request.printsJSON {
            let document = SessionListDocument(sessions: listed.map { SessionRecord($0) }, sessionsLeftOut: leftOutCount)
            return SessionCommandResult(output: try SessionCommandJSON.text(document), notes: listing.failures)
        }
        guard !listed.isEmpty else {
            return SessionCommandResult(
                notes: listing.failures + ["No \(request.onlyRunning ? "running sessions" : "sessions") \(listing.place)."])
        }
        let lines = SessionLines(showsProject: listing.project == nil)
        return SessionCommandResult(
            output: SessionTextFence().around(listed.map(lines.line).joined(separator: "\n")),
            notes: listing.failures + ["\(CountedNoun.phrase(count: sessions.count, singular: "session")) \(listing.place)."]
                + (leftOutCount > 0 ? ["Listed the latest \(listed.count). Use --limit for more."] : []))
    }
}
