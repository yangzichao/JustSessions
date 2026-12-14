import AppKit

@MainActor
final class TextScrollPlaceKeeper {
    private static let pauseBeforeLayingOutTheRest: Duration = .milliseconds(120)
    private static let pauseBetweenSteps: Duration = .milliseconds(1)

    private weak var scrollView: NSScrollView?
    private let recordPlace: (FilesPanelScrollPlace) -> Void
    private var readingPlace: ScrolledTextLayout.Place?
    private var viewportTopAtReadingPlace: CGFloat?
    private var isReturningToReadingPlace = false
    private var layoutOfTheRest: Task<Void, Never>?
    private var observations: [any NSObjectProtocol] = []

    init(
        scrollView: NSScrollView, place: FilesPanelScrollPlace?, recordPlace: @escaping (FilesPanelScrollPlace) -> Void
    ) {
        self.scrollView = scrollView
        self.recordPlace = recordPlace
        if case .character(let index, let offset) = place {
            readingPlace = ScrolledTextLayout.Place(characterIndex: index, offset: offset)
        }
        layout?.layOutOnlyWhatIsNeeded()
        let clipView = scrollView.contentView
        clipView.postsBoundsChangedNotifications = true
        clipView.postsFrameChangedNotifications = true
        observe(NSView.frameDidChangeNotification, of: clipView) { $0.returnToReadingPlace() }
        observe(NSView.boundsDidChangeNotification, of: clipView) { $0.readingPlaceMayHaveMoved() }
        if let textView = scrollView.documentView {
            textView.postsFrameChangedNotifications = true
            observe(NSView.frameDidChangeNotification, of: textView) { $0.textViewMayHaveANewWidth() }
        }
    }

    func stop() {
        layoutOfTheRest?.cancel()
        for observation in observations { NotificationCenter.default.removeObserver(observation) }
        observations = []
    }

    func keepingPlace(whileChangingText changeText: () -> Void) {
        isReturningToReadingPlace = true
        changeText()
        returnToReadingPlace()
        layOutTheRestAfterAPause()
    }

    private var layout: ScrolledTextLayout? { ScrolledTextLayout(scrollView) }

    private func observe(
        _ name: Notification.Name, of view: NSView, _ action: @escaping @MainActor @Sendable (TextScrollPlaceKeeper) -> Void
    ) {
        observations.append(
            NotificationCenter.default.addObserver(forName: name, object: view, queue: nil) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    action(self)
                }
            })
    }

    private func textViewMayHaveANewWidth() {
        guard let layout, !layout.isTextAsWideAsItsView else { return }
        isReturningToReadingPlace = true
        layout.fitTextToItsView()
        returnToReadingPlace()
        layOutTheRestAfterAPause()
    }

    private func readingPlaceMayHaveMoved() {
        guard !isReturningToReadingPlace, let layout, layout.showsText, layout.isTextAsWideAsItsView,
            layout.viewportTop != viewportTopAtReadingPlace, let place = layout.placeAtViewportTop
        else { return }
        readingPlace = place
        viewportTopAtReadingPlace = layout.viewportTop
        recordPlace(.character(index: place.characterIndex, offset: place.offset))
    }

    private func returnToReadingPlace() {
        isReturningToReadingPlace = true
        scrollToReadingPlace()
        DispatchQueue.main.async { [weak self] in self?.isReturningToReadingPlace = false }
    }

    private func scrollToReadingPlace() {
        guard let layout, layout.showsText else { return }
        layout.scroll(to: readingPlace)
        viewportTopAtReadingPlace = layout.viewportTop
    }

    private func layOutTheRestAfterAPause() {
        layoutOfTheRest?.cancel()
        layoutOfTheRest = Task { [weak self] in
            try? await Task.sleep(for: Self.pauseBeforeLayingOutTheRest)
            while !Task.isCancelled, self?.layOutMoreText() == true {
                try? await Task.sleep(for: Self.pauseBetweenSteps)
            }
        }
    }

    private func layOutMoreText() -> Bool {
        guard !isReturningToReadingPlace else { return true }
        guard let layout, layout.showsText else { return false }
        isReturningToReadingPlace = true
        defer { isReturningToReadingPlace = false }
        let hasLaidOutMore = layout.layOutMoreText()
        scrollToReadingPlace()
        return hasLaidOutMore
    }
}
