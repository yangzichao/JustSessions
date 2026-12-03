import AppKit
import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectFileDiffMeasurements {
    private static let swiftLines = [
        "/// A window's saved place, read back as it opens.",
        "struct SavedPlace: Codable, Equatable {",
        "    let frame: CGRect",
        "    var isZoomed = false",
        "    @MainActor",
        "    func restore(in window: NSWindow?) -> Bool {",
        "        guard let window, frame.width > 120 else { return false }",
        "        window.setFrame(frame, display: true) // Keeps the title bar on screen.",
        "        return window.title.hasPrefix(\"JustSessions\") || isZoomed",
        "    }",
        "}",
    ]

    private static func megabyteDiff() -> ProjectFileDiff {
        var lines: [ProjectFileDiff.Line] = []
        var byteCount = 0
        var lineNumber = 0
        while byteCount < ProjectFileDiff.byteLimit {
            if lineNumber % 30 == 0 {
                let header = "@@ -\(lineNumber + 1),30 +\(lineNumber + 1),30 @@"
                lines.append(.hunk(header))
                byteCount += header.utf8.count + 1
            }
            let text = swiftLines[lineNumber % swiftLines.count]
            switch lineNumber % 3 {
            case 0: lines.append(.removed(text))
            case 1: lines.append(.added(text))
            default: lines.append(.context(text))
            }
            byteCount += text.utf8.count + 2
            lineNumber += 1
        }
        return ProjectFileDiff(lines: lines, isBinary: false, isTruncated: true)
    }

    @Test func showingAMegabyteDiffOfSwift() throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let plainDiff = Self.megabyteDiff()
        let scenario = "Swift diff, \(plainDiff.lines.count) lines"

        var coloredDiff = plainDiff
        perfReport(
            scenario, "tokens, background",
            TextViewMeasurement.median { coloredDiff = plainDiff.withSyntaxTokens(forFileAt: "Model.swift") })
        perfReport(scenario, "tokens", coloredDiff.lineTextTokens.reduce(0) { $0 + $1.count })

        let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        let colors = ProjectFileDiffColors(theme: ResolvedAppTheme(.justSessions), isDark: false)
        perfReport(
            scenario, "main thread, without tokens",
            try TextViewMeasurement.median {
                try TextViewMeasurement.makeTextView().textStorage?.setAttributedString(
                    ProjectFileDiffAttributedText.make(plainDiff, font: font, colors: colors))
            })
        perfReport(
            scenario, "main thread, with tokens",
            try TextViewMeasurement.median {
                try TextViewMeasurement.makeTextView().textStorage?.setAttributedString(
                    ProjectFileDiffAttributedText.make(coloredDiff, font: font, colors: colors))
            })
        let coloredText = ProjectFileDiffAttributedText.make(coloredDiff, font: font, colors: colors)
        perfReport(
            scenario, "of which setting built text",
            try TextViewMeasurement.median { try TextViewMeasurement.makeTextView().textStorage?.setAttributedString(coloredText) })
        perfReport(
            scenario, "main thread, line numbers",
            TextViewMeasurement.median { _ = ProjectFileDiffLineNumberGutter(diff: coloredDiff, shownText: coloredText, colors: colors) })
    }
}
