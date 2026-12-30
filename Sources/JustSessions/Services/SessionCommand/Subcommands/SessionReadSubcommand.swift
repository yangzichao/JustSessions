import Foundation

struct SessionReadSubcommand {
    let catalog: SessionCatalog

    func result(of request: SessionReadRequest) async throws -> SessionCommandResult {
        let listing = try await catalog.listing(in: request.scopeIncludingArchived)
        let sessions = listing.sessions.filter { $0.conversation.sessionID.lowercased() == request.sessionID.lowercased() }
        guard let session = sessions.first else {
            return SessionCommandResult(
                notes: listing.failures + [
                    "No session \(request.sessionID) \(listing.place)."
                        + (listing.project == nil ? "" : " Try --project or --all-projects.")
                ], exitStatus: .failed)
        }
        guard sessions.count == 1 else {
            let copies = sessions.map { "--project \($0.conversation.projectLocation.copyablePath)" }.joined(separator: ", ")
            return SessionCommandResult(
                notes: ["\(request.sessionID) is in several places. Choose one: \(copies)."], exitStatus: .failed)
        }
        let excerpt = try await SessionExcerptReader(conversation: session.conversation).read(request.part)
        if request.printsJSON {
            let document = SessionExcerptDocument(session: SessionRecord(session), excerpt: excerpt)
            return SessionCommandResult(output: try SessionCommandJSON.text(document), notes: listing.failures)
        }
        return SessionCommandResult(
            output: SessionTextFence().around(SessionExcerptText(session: session, excerpt: excerpt).text), notes: listing.failures)
    }
}

extension SessionReadRequest {
    fileprivate var scopeIncludingArchived: SessionCatalogScope {
        var scope = scope
        scope.includesArchived = true
        return scope
    }
}
