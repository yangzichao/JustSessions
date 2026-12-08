public enum PhoneQuickKey: String, Codable, CaseIterable, Sendable {
    case escape
    case up
    case down
    case enter
    case tab
    case backTab
    case interrupt

    public var tmuxKeyName: String {
        switch self {
        case .escape: "Escape"
        case .up: "Up"
        case .down: "Down"
        case .enter: "Enter"
        case .tab: "Tab"
        case .backTab: "BTab"
        case .interrupt: "C-c"
        }
    }

    public var label: String {
        switch self {
        case .escape: "Esc"
        case .up: "↑"
        case .down: "↓"
        case .enter: "⏎"
        case .tab: "Tab"
        case .backTab: "⇧Tab"
        case .interrupt: "^C"
        }
    }
}
