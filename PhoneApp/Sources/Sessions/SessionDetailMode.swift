import SwiftUI

enum SessionDetailMode: String, CaseIterable, Identifiable {
    case chat
    case terminal

    var id: Self { self }

    var label: LocalizedStringKey {
        switch self {
        case .chat: "Chat"
        case .terminal: "Terminal"
        }
    }
}
