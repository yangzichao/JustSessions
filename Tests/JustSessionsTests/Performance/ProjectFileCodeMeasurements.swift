import AppKit
import Foundation
import Testing

@testable import JustSessions

@Suite(.serialized)
@MainActor
struct ProjectFileCodeMeasurements {
    static let runCount = 5

    nonisolated private static let fixtures: [(name: String, unit: String)] = [
        (
            "Sources.swift",
            """
            /// A window's saved place, read back as it opens.
            struct SavedPlace: Codable, Equatable {
                let frame: CGRect
                var isZoomed = false

                @MainActor
                func restore(in window: NSWindow?) -> Bool {
                    guard let window, frame.width > 120 else { return false }
                    window.setFrame(frame, display: true) // Keeps the title bar on screen.
                    return window.title.hasPrefix("JustSessions") || isZoomed
                }
            }

            """
        ),
        ("data.json", #"{"name": "value", "count": 42, "ok": true, "list": [1, 2.5, null], "nested": {"key": "text"}},"# + "\n"),
        (
            "page.html",
            #"<div class="card"><a href="/x">Link &amp; more</a><script>let a = 1</script><style>.card { color: red; }</style></div>"#
                + "\n"
        ),
    ]

    @Test(arguments: fixtures.map(\.name))
    func openingAMegabyteOfCode(fileName: String) throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let unit = try #require(Self.fixtures.first { $0.name == fileName }).unit
        let text = String(repeating: unit, count: ProjectFilePreviewContent.textByteLimit / unit.utf8.count)
        let scenario = "\(fileName), \(text.utf8.count) bytes"

        var content: ProjectFilePreviewContent?
        perfReport(scenario, "loader, plain text", try Self.median { content = try Self.load(text, named: "notes.txt") })
        perfReport(scenario, "loader, with tokens", try Self.median { content = try Self.load(text, named: fileName) })
        guard case .code(let code, _) = content else {
            Issue.record("Expected code, got \(String(describing: content))")
            return
        }
        perfReport(scenario, "tokens", code.tokens.count)

        let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        let colors = ProjectFileSyntaxColors(theme: ResolvedAppTheme(.justSessions), isDark: false)
        perfReport(
            scenario, "main thread, string as before",
            try Self.median {
                let textView = try Self.makeTextView()
                textView.font = font
                textView.string = text
            })
        perfReport(
            scenario, "main thread, attributed without tokens",
            try Self.median {
                try Self.makeTextView().textStorage?.setAttributedString(
                    ProjectFileCodeAttributedText.make(text, tokens: [], font: font, colors: colors))
            })
        perfReport(
            scenario, "main thread, attributed with tokens",
            try Self.median {
                try Self.makeTextView().textStorage?.setAttributedString(
                    ProjectFileCodeAttributedText.make(code.text, tokens: code.tokens, font: font, colors: colors))
            })
        let coloredText = ProjectFileCodeAttributedText.make(code.text, tokens: code.tokens, font: font, colors: colors)
        perfReport(
            scenario, "of which setting built text",
            try Self.median { try Self.makeTextView().textStorage?.setAttributedString(coloredText) })
    }

    private static func load(_ text: String, named name: String) throws -> ProjectFilePreviewContent {
        let file = ProjectFileReference(host: .ssh("devbox"), path: "/home/me/api/\(name)", projectPath: "/home/me/api")
        return try ProjectFilePreviewLoader.content(of: file, copiesFolder: FileManager.default.temporaryDirectory) { _, _ in
            ProjectFileBytes(data: Data(text.utf8), byteCount: Int64(text.utf8.count))
        }
    }

    private static func makeTextView() throws -> NSTextView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.frame = NSRect(x: 0, y: 0, width: 600, height: 800)
        return try #require(scrollView.documentView as? NSTextView)
    }

    private static func median(_ work: () throws -> Void) rethrows -> Duration {
        var times: [Duration] = []
        for _ in 0..<runCount {
            let start = ContinuousClock.now
            try work()
            times.append(ContinuousClock.now - start)
        }
        return times.sorted()[times.count / 2]
    }
}
