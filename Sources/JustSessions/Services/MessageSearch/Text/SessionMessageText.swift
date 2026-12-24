import Foundation

struct SessionMessageText: Sendable, Equatable {
    struct Entry: Sendable, Equatable {
        let id: Int
        let segments: [String]
    }

    let entries: [Entry]
}
