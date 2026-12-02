import AppKit
import SyntaxTint

struct ProjectFileSyntaxColors: Equatable {
    private let colorsByKind: [SyntaxTokenKind: NSColor]

    init(theme: ResolvedAppTheme, isDark: Bool) {
        colorsByKind = theme.colors(isDark: isDark).syntaxHexColors.mapValues { NSColor(hexValue: $0) }
    }

    func color(for kind: SyntaxTokenKind) -> NSColor {
        colorsByKind[kind, default: .labelColor]
    }
}
