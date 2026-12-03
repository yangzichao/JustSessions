import AppKit

struct ProjectFileDiffColors: Equatable {
    let syntax: SyntaxTokenColors
    let addedLineSurface: NSColor
    let removedLineSurface: NSColor
    let hunkLineSurface: NSColor
    let hunkText: NSColor
    let noteText: NSColor
    let lineNumberText: NSColor

    init(theme: ResolvedAppTheme, isDark: Bool) {
        let colors = theme.colors(isDark: isDark)
        syntax = SyntaxTokenColors(theme: theme, isDark: isDark)
        addedLineSurface = NSColor(hexValue: colors.diffHexColors.addedLineSurface)
        removedLineSurface = NSColor(hexValue: colors.diffHexColors.removedLineSurface)
        hunkLineSurface = NSColor(hexValue: colors.diffHexColors.hunkLineSurface)
        hunkText = NSColor(hexValue: colors.diffHexColors.hunkText)
        noteText = NSColor(hexValue: colors.tertiaryText)
        lineNumberText = NSColor(hexValue: colors.lineNumberText)
    }
}
