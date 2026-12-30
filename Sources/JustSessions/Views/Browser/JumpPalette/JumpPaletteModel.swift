import Observation

@MainActor
@Observable
final class JumpPaletteModel {
    private let items: JumpPaletteItems
    private(set) var results: JumpPaletteResults
    private(set) var highlightedTarget: JumpPaletteItem.Target?

    @ObservationIgnored private let onChoose: (JumpPaletteChoice) -> Void
    @ObservationIgnored let onClose: () -> Void

    var typedText = "" {
        didSet {
            guard typedText != oldValue else { return }
            results = JumpPaletteResults(of: items, matching: typedText)
            highlightedTarget = results.items.first?.target
        }
    }

    init(items: JumpPaletteItems, onChoose: @escaping (JumpPaletteChoice) -> Void, onClose: @escaping () -> Void) {
        self.items = items
        self.onChoose = onChoose
        self.onClose = onClose
        results = JumpPaletteResults(of: items, matching: "")
        highlightedTarget = results.items.first?.target
    }

    var highlightedItem: JumpPaletteItem? {
        results.items.first { $0.target == highlightedTarget }
    }

    func moveHighlight(by offset: Int) {
        let shownItems = results.items
        guard let index = shownItems.firstIndex(where: { $0.target == highlightedTarget }) else { return }
        highlightedTarget = shownItems[min(max(index + offset, 0), shownItems.count - 1)].target
    }

    func chooseHighlighted(resumingSession: Bool = false) {
        guard let highlightedItem else { return }
        choose(highlightedItem, resumingSession: resumingSession)
    }

    func choose(_ item: JumpPaletteItem, resumingSession: Bool = false) {
        onChoose(JumpPaletteChoice(target: item.target, resumesSession: resumingSession))
    }
}
