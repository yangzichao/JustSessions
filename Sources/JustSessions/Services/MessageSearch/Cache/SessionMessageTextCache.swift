import Foundation

struct SessionMessageTextCache: Sendable {
    static let formatVersion = 5
    static let unlistedRetention: TimeInterval = 30 * 24 * 60 * 60

    let directory: URL

    static let standard = SessionMessageTextCache(
        directory: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(AppIdentity.currentBundleIdentifier)
            .appendingPathComponent("SessionMessages", isDirectory: true)
    )

    struct ResumableText: Sendable {
        let text: SessionMessageText
        let state: SessionMessageTextResumeState
    }

    enum Lookup: Sendable {
        case current(SearchableSessionText)
        case changed(ResumableText?)
        case missing
    }

    private struct Header: Codable {
        let version: Int
        let conversationID: String
        let fingerprint: SessionMessageTextFingerprint
        let resumeState: SessionMessageTextResumeState?
    }

    private static let magic = Data("JSMSGTXT".utf8)
    private static let maximumHeaderByteCount = 1 << 20

    func lookup(for conversationID: String, fingerprint: SessionMessageTextFingerprint) -> Lookup {
        guard let saved = try? Data(contentsOf: file(for: conversationID)), let (header, textData) = try? Self.parts(of: saved),
            header.version == Self.formatVersion, header.conversationID == conversationID
        else { return .missing }
        if header.fingerprint == fingerprint {
            return SearchableSessionText(decoding: textData).map(Lookup.current) ?? .missing
        }
        guard let state = header.resumeState, header.fingerprint.sourceFilePath == fingerprint.sourceFilePath,
            let text = SearchableSessionText(decoding: textData)?.text, state.isConsistent(with: text)
        else { return .changed(nil) }
        return .changed(ResumableText(text: text, state: state))
    }

    func save(
        _ text: SearchableSessionText, resumeState: SessionMessageTextResumeState? = nil,
        for conversationID: String, fingerprint: SessionMessageTextFingerprint
    ) {
        let header = Header(version: Self.formatVersion, conversationID: conversationID, fingerprint: fingerprint, resumeState: resumeState)
        guard let headerData = try? JSONEncoder().encode(header) else { return }
        var data = Self.magic
        withUnsafeBytes(of: UInt32(headerData.count).bigEndian) { data.append(contentsOf: $0) }
        data.append(headerData)
        data.append(text.encoded())
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: file(for: conversationID), options: .atomic)
    }

    func removeText(ofSessionsOtherThan listedConversationIDs: Set<String>, now: Date = .now) {
        let listedFileNames = Set(listedConversationIDs.map(Self.fileName(for:)))
        guard
            let files = try? FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: [.contentModificationDateKey]
            )
        else { return }
        for file in files where !listedFileNames.contains(file.lastPathComponent) {
            let savedAt = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
            if now.timeIntervalSince(savedAt) > Self.unlistedRetention { try? FileManager.default.removeItem(at: file) }
        }
    }

    private static func parts(of saved: Data) throws -> (header: Header, textData: Data) {
        let lengthByteCount = MemoryLayout<UInt32>.size
        let start = saved.prefix(magic.count + lengthByteCount)
        guard start.count == magic.count + lengthByteCount, start.prefix(magic.count) == magic
        else { throw CocoaError(.fileReadCorruptFile) }
        let headerByteCount = start.suffix(lengthByteCount).reduce(0) { $0 << 8 | Int($1) }
        let headerData = saved.dropFirst(start.count).prefix(headerByteCount)
        guard headerByteCount <= maximumHeaderByteCount, headerData.count == headerByteCount
        else { throw CocoaError(.fileReadCorruptFile) }
        return (try JSONDecoder().decode(Header.self, from: headerData), saved.dropFirst(start.count + headerByteCount))
    }

    private func file(for conversationID: String) -> URL {
        directory.appendingPathComponent(Self.fileName(for: conversationID))
    }

    private static func fileName(for conversationID: String) -> String {
        (conversationID.addingPercentEncoding(withAllowedCharacters: fileNameCharacters) ?? conversationID) + ".json"
    }

    private static let fileNameCharacters = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_."
    )
}
