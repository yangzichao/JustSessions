import SwiftUI

struct ToolCallRow: View {
    let text: String
    @State private var isExpanded = false

    var body: some View {
        Button {
            withAnimation(.snappy) { isExpanded.toggle() }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: ToolCallSymbol.name(for: text))
                    .font(.caption.weight(.semibold))
                    .frame(width: 16)
                Text(text)
                    .font(.system(.caption, design: .monospaced))
                    .lineLimit(isExpanded ? nil : 1)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color(.secondarySystemBackground).opacity(0.7), in: .rect(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

enum ToolCallSymbol {
    static func name(for toolLine: String) -> String {
        let toolName = toolLine.prefix { $0.isLetter }.lowercased()
        switch toolName {
        case "bash", "shell", "run", "exec", "command": return "terminal"
        case "read", "view", "cat", "open": return "doc.text"
        case "edit", "write", "update", "patch", "multiedit", "apply": return "pencil"
        case "grep", "glob", "search", "find", "ls", "list": return "magnifyingglass"
        case "web", "webfetch", "websearch", "fetch": return "globe"
        case "task", "agent": return "person.2"
        case "todo", "todowrite": return "checklist"
        default: return "wrench.and.screwdriver"
        }
    }
}
