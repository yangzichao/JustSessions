import SwiftUI

struct ToolBadgeView: View {
    let toolName: String
    var size: CGFloat = 38

    var body: some View {
        Text(ToolBadgeStyle.monogram(for: toolName))
            .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(ToolBadgeStyle.color(for: toolName).gradient, in: .rect(cornerRadius: size * 0.26, style: .continuous))
            .accessibilityHidden(true)
    }
}

enum ToolBadgeStyle {
    private static let palette: [Color] = [.orange, .teal, .indigo, .pink, .mint, .purple, .cyan, .brown]

    static func monogram(for toolName: String) -> String {
        let firstWord = toolName.split(separator: " ").first.map(String.init) ?? toolName
        guard let first = firstWord.first else { return "?" }
        return String(first).uppercased() + firstWord.dropFirst().prefix(1).lowercased()
    }

    static func color(for toolName: String) -> Color {
        switch toolName.lowercased() {
        case let name where name.contains("claude"): return .orange
        case let name where name.contains("codex"): return .teal
        case let name where name.contains("gemini"): return .indigo
        case let name where name.contains("opencode"): return .gray
        default:
            let index = toolName.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF } % palette.count
            return palette[index]
        }
    }
}
