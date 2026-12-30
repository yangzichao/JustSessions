import Foundation
import Testing

@testable import JustSessions

@MainActor
struct JumpPaletteModelTests {
    private static func item(_ title: String) -> JumpPaletteItem {
        JumpPaletteItem(
            target: .conversation(title), title: title, provider: .codex, projectName: "app", hostName: nil,
            searchableText: JumpPaletteSearchableText(title: title, projectName: "app", details: []))
    }

    @Test func theHighlightStartsAtTheFirstResultAndStopsAtTheEnds() {
        let model = JumpPaletteModel(
            items: JumpPaletteItems(sessions: ["one", "two", "three"].map(Self.item)), onChoose: { _ in }, onClose: {})
        #expect(model.highlightedItem?.title == "one")
        model.moveHighlight(by: -1)
        #expect(model.highlightedItem?.title == "one")
        model.moveHighlight(by: 8)
        #expect(model.highlightedItem?.title == "three")

        model.typedText = "t"
        #expect(model.highlightedItem?.title == "two")
        model.typedText = "nothing"
        #expect(model.highlightedItem == nil)
    }

    @Test func returnChoosesTheHighlightedItemAndNothingWithoutOne() {
        var choices: [JumpPaletteChoice] = []
        let model = JumpPaletteModel(
            items: JumpPaletteItems(sessions: ["one", "two"].map(Self.item)), onChoose: { choices.append($0) }, onClose: {})
        model.moveHighlight(by: 1)
        model.chooseHighlighted()
        model.chooseHighlighted(resumingSession: true)
        model.typedText = "nothing"
        model.chooseHighlighted()

        #expect(
            choices == [
                JumpPaletteChoice(target: .conversation("two"), resumesSession: false),
                JumpPaletteChoice(target: .conversation("two"), resumesSession: true),
            ])
    }
}
