import Foundation

struct ProjectFileMedia: Hashable, Sendable {
    let fileURL: URL
    let isAudioOnly: Bool
    let modificationDate: Date?
}
