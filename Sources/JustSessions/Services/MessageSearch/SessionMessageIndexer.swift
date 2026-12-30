import Foundation

@MainActor
final class SessionMessageIndexer: ObservableObject {
    typealias Reader =
        @Sendable (
            Conversation, SessionMessageTextFingerprint, SessionMessageTextCache
        ) async -> SearchableSessionText?

    struct Progress: Equatable {
        let readCount: Int
        let totalCount: Int
    }

    @Published private(set) var progress: Progress?
    @Published private(set) var revision = 0

    let index: SessionMessageIndex
    private let reader: Reader
    private var users: Set<UUID> = []
    private var conversationsByUser: [UUID: [Conversation]] = [:]
    private var removedHosts: Set<SessionHost> = []
    private var desiredConversations: [Conversation] = []
    private var desiredGeneration = 0
    private var activeUpdateID: UUID?
    private var updateTask: Task<Void, Never>?
    private var unloadTask: Task<Void, Never>?
    private var retryTask: Task<Void, Never>?
    private var consecutiveFailures = 0
    var waitBeforeRetry: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    nonisolated static let concurrentReadCount = max(3, ProcessInfo.processInfo.activeProcessorCount / 2)
    var unloadDelay: Duration = .seconds(60)
    var publishInterval: Duration = .milliseconds(250)
    var retryDelay: Duration = .seconds(1)

    init(
        index: SessionMessageIndex = SessionMessageIndex(),
        reader: @escaping Reader = { conversation, fingerprint, cache in
            await SessionMessageIndex.searchableText(of: conversation, fingerprint: fingerprint, cache: cache)
        }
    ) {
        self.index = index
        self.reader = reader
    }

    func beginUse(by user: UUID) {
        users.insert(user)
        unloadTask?.cancel()
        unloadTask = nil
    }

    func endUse(by user: UUID) {
        guard users.remove(user) != nil else { return }
        conversationsByUser[user] = nil
        guard !users.isEmpty else {
            desiredGeneration &+= 1
            let generation = desiredGeneration
            retryTask?.cancel()
            retryTask = nil
            consecutiveFailures = 0
            desiredConversations = []
            activeUpdateID = nil
            updateTask?.cancel()
            updateTask = nil
            progress = nil
            let index = index
            unloadTask = Task { [weak self, index, unloadDelay] in
                await index.advanceGeneration(to: generation)
                try? await Task.sleep(for: unloadDelay)
                guard !Task.isCancelled, self?.users.isEmpty == true else { return }
                await index.removeAll()
            }
            return
        }

        Task { [weak self] in await self?.applyDesiredConversations() }
    }

    func removeHost(_ host: SessionHost) {
        guard removedHosts.insert(host).inserted else { return }
        Task { [weak self] in await self?.applyDesiredConversations() }
    }

    func restoreHost(_ host: SessionHost) {
        guard removedHosts.remove(host) != nil else { return }
        Task { [weak self] in await self?.applyDesiredConversations() }
    }

    func update(with conversations: [Conversation], for user: UUID) async {
        guard users.contains(user) else { return }
        guard conversationsByUser[user] != conversations else { return }
        conversationsByUser[user] = conversations
        await applyDesiredConversations()
    }

    private func applyDesiredConversations() async {
        let conversations = unionOfUsersConversations()
        guard conversations != desiredConversations else { return }
        retryTask?.cancel()
        retryTask = nil
        consecutiveFailures = 0
        desiredConversations = conversations
        desiredGeneration &+= 1
        let generation = desiredGeneration
        let sessions = await index.keepOnlyListedSessionsReturningThoseToRead(conversations, generation: generation)
        guard generation == desiredGeneration, !users.isEmpty else { return }
        guard updateTask == nil else { return }
        startUpdate(sessions, conversations: conversations, generation: generation)
    }

    private func unionOfUsersConversations() -> [Conversation] {
        var byID: [String: Conversation] = [:]
        for conversations in conversationsByUser.values {
            for conversation in conversations where !removedHosts.contains(conversation.host) {
                if let found = byID[conversation.id], found.updatedAt > conversation.updatedAt { continue }
                byID[conversation.id] = conversation
            }
        }
        return byID.values.sorted {
            if $0.updatedAt != $1.updatedAt { return $0.updatedAt > $1.updatedAt }
            return $0.id < $1.id
        }
    }

    private func startUpdate(
        _ sessions: [(Conversation, SessionMessageTextFingerprint)],
        conversations: [Conversation],
        generation: Int
    ) {
        let id = UUID()
        activeUpdateID = id
        let index = index
        let reader = reader
        updateTask = Task { [weak self] in
            var hadFailures = false
            if !sessions.isEmpty {
                hadFailures = await self?.read(sessions, generation: generation, into: index, reader: reader) ?? false
            }
            await self?.finishUpdate(id: id, conversations: conversations, generation: generation, hadFailures: hadFailures)
        }
    }

    private func finishUpdate(id: UUID, conversations: [Conversation], generation: Int, hadFailures: Bool) async {
        guard activeUpdateID == id else { return }
        activeUpdateID = nil
        updateTask = nil
        guard !users.isEmpty else { return }

        guard generation == desiredGeneration, conversations == desiredConversations else {
            let nextGeneration = desiredGeneration
            let nextConversations = desiredConversations
            let sessions = await index.keepOnlyListedSessionsReturningThoseToRead(nextConversations, generation: nextGeneration)
            guard nextGeneration == desiredGeneration, !users.isEmpty, updateTask == nil else { return }
            startUpdate(sessions, conversations: nextConversations, generation: nextGeneration)
            return
        }

        progress = nil
        revision &+= 1
        await index.removeSavedText(
            ofSessionsOtherThan: Set(conversations.map(\.id)), generation: generation
        )
        guard generation == desiredGeneration, !users.isEmpty else { return }
        if hadFailures { scheduleRetry(generation: generation) } else { consecutiveFailures = 0 }
    }

    private func scheduleRetry(generation: Int) {
        retryTask?.cancel()
        let delay = min(retryDelay * (1 << min(consecutiveFailures, 5)), .seconds(30))
        consecutiveFailures += 1
        retryTask = Task { [weak self, waitBeforeRetry] in
            do { try await waitBeforeRetry(delay) } catch { return }
            guard !Task.isCancelled, let self, !self.users.isEmpty,
                generation == self.desiredGeneration
            else { return }
            self.retryTask = nil
            let conversations = self.desiredConversations
            let sessions = await self.index.keepOnlyListedSessionsReturningThoseToRead(conversations, generation: generation)
            guard !Task.isCancelled, generation == self.desiredGeneration, self.updateTask == nil else { return }
            self.startUpdate(sessions, conversations: conversations, generation: generation)
        }
    }

    private func read(
        _ sessions: [(Conversation, SessionMessageTextFingerprint)],
        generation: Int,
        into index: SessionMessageIndex,
        reader: @escaping Reader
    ) async -> Bool {
        let cache = index.cache
        var hadFailures = false
        var lastPublished = ContinuousClock.now
        progress = Progress(readCount: 0, totalCount: sessions.count)
        await withTaskGroup(of: (String, SessionMessageTextFingerprint, SearchableSessionText?).self) { group in
            var remaining = sessions.makeIterator()
            func readNext() {
                guard let (conversation, fingerprint) = remaining.next() else { return }
                group.addTask {
                    let text = await reader(conversation, fingerprint, cache)
                    return (conversation.id, fingerprint, text)
                }
            }
            for _ in 0..<Self.concurrentReadCount { readNext() }
            var readCount = 0
            for await (conversationID, fingerprint, text) in group {
                if let text {
                    await index.add(text, fingerprint: fingerprint, for: conversationID, generation: generation)
                } else {
                    hadFailures = true
                }
                readCount += 1
                if generation == desiredGeneration, ContinuousClock.now - lastPublished >= publishInterval {
                    lastPublished = .now
                    progress = Progress(readCount: readCount, totalCount: sessions.count)
                    revision &+= 1
                }
                if !Task.isCancelled { readNext() }
            }
        }
        return hadFailures && !Task.isCancelled
    }
}
