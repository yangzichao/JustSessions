import JustSessionsAppearance
import SyntaxTint

extension AppThemeColors {
    static func syntaxColors(terminal: TerminalColorScheme, comment: UInt32, codeSurfaces: [UInt32]) -> [SyntaxTokenKind: UInt32] {
        let orange = ThemeColorContrast.blend(terminal.ansiRed, with: terminal.ansiYellow, fraction: 0.5)
        let pink = ThemeColorContrast.blend(terminal.ansiRed, with: terminal.ansiMagenta, fraction: 0.5)
        return Dictionary(
            uniqueKeysWithValues: SyntaxTokenKind.allCases.map { kind in
                let hue =
                    switch kind {
                    case .comment: comment
                    case .keyword: terminal.ansiMagenta
                    case .string: terminal.ansiGreen
                    case .number, .literal: orange
                    case .type: terminal.ansiYellow
                    case .function: terminal.ansiBlue
                    case .attribute: pink
                    case .tag, .variable: terminal.ansiRed
                    case .key: terminal.ansiCyan
                    }
                return (kind, ThemeColorContrast.readableText(hue, on: codeSurfaces))
            })
    }
}
