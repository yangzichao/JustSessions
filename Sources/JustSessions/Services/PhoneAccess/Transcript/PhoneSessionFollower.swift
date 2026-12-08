import Foundation
import JustSessionsPhoneProtocol

@MainActor
final class PhoneSessionFollower {
    nonisolated static let screenLineCount = 15
    static let transcriptRereadInterval: TimeInterval = 5
    static let screenDelayAfterInput: Duration = .milliseconds(300)
    static let screenAfterInputDuration: TimeInterval = 5

    let tmuxSessionName: String
    private let connection: PhoneAccessConnection
    private weak var service: PhoneAccessService?
    private var transcriptSource: TranscriptPageSource?
    private var transcriptSourceKey: String?
    private var lastFileFingerprint: PhoneTranscriptFileFingerprint?
    private var lastTranscriptReadAt = Date.distantPast
    private var lastSentMessages: [PhoneTranscriptMessage]?
    private var lastSentScreen: [String]?
    private var isReadingTranscript = false
    private var isCapturingScreen = false
    private var showsScreenUntil = Date.distantPast

    init(tmuxSessionName: String, connection: PhoneAccessConnection, service: PhoneAccessService) {
        self.tmuxSessionName = tmuxSessionName
        self.connection = connection
        self.service = service
    }

    func refresh(now: Date = .now) {
        guard let service, let session = service.runningSession(named: tmuxSessionName) else {
            connection.send(.refused(.sessionNotFound))
            return
        }
        refreshTranscript(of: session.conversation, now: now)
        let showsScreen = session.summary.status == .waiting || session.conversation == nil || now < showsScreenUntil
        if showsScreen {
            captureScreen(using: service.tmuxCommands())
        } else if lastSentScreen?.isEmpty == false {
            sendScreen([])
        }
    }

    func inputSent() async {
        showsScreenUntil = Date.now.addingTimeInterval(Self.screenAfterInputDuration)
        try? await Task.sleep(for: Self.screenDelayAfterInput)
        refresh()
    }

    private func refreshTranscript(of conversation: Conversation?, now: Date) {
        guard let conversation, !isReadingTranscript else { return }
        let key = conversation.id + "|" + conversation.sourceFile.path
        if key != transcriptSourceKey {
            transcriptSourceKey = key
            transcriptSource = PhoneTranscriptReader.makeSource(for: conversation)
            lastFileFingerprint = nil
        }
        let fingerprint = PhoneTranscriptFileFingerprint(of: conversation.sourceFile)
        guard fingerprint != lastFileFingerprint || now.timeIntervalSince(lastTranscriptReadAt) >= Self.transcriptRereadInterval,
            let source = transcriptSource
        else { return }
        lastFileFingerprint = fingerprint
        lastTranscriptReadAt = now
        isReadingTranscript = true
        Task {
            let messages = await PhoneTranscriptReader.latestMessages(from: source)
            self.isReadingTranscript = false
            guard let messages, messages != self.lastSentMessages else { return }
            self.lastSentMessages = messages
            self.connection.send(.transcript(sessionID: self.tmuxSessionName, messages: messages))
        }
    }

    private func captureScreen(using commands: PhoneTmuxCommands?) {
        guard let commands, !isCapturingScreen else { return }
        isCapturingScreen = true
        let sessionName = tmuxSessionName
        Task {
            let lines = await Task.detached(priority: .userInitiated) {
                commands.bottomLines(of: sessionName, count: Self.screenLineCount)
            }.value
            self.isCapturingScreen = false
            guard let lines, lines != self.lastSentScreen else { return }
            self.sendScreen(lines)
        }
    }

    private func sendScreen(_ lines: [String]) {
        lastSentScreen = lines
        connection.send(.screen(sessionID: tmuxSessionName, lines: lines))
    }
}

struct PhoneTranscriptFileFingerprint: Equatable {
    let size: UInt64
    let modifiedAt: Date

    init?(of file: URL) {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
            let size = attributes[.size] as? UInt64, let modifiedAt = attributes[.modificationDate] as? Date
        else { return nil }
        self.size = size
        self.modifiedAt = modifiedAt
    }
}
