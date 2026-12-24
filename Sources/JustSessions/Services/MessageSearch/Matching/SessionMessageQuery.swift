import Foundation

struct SessionMessageQuery: Sendable, Equatable {
    let text: String
    let foldedBytes: [UInt8]

    init?(_ typedText: String) {
        let text = typedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        self.text = text
        foldedBytes = Array(SessionMessageFolding.folded(text).utf8)
    }
}
