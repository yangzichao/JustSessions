import SwiftUI

@MainActor
final class HoverCardController<Target: Hashable, Anchor: Equatable>: ObservableObject, HoverCardEventHandling {
    struct ShownCard: Equatable {
        let target: Target
        let anchor: Anchor
    }

    @Published private(set) var shownCard: ShownCard?
    private var timing = HoverCardTiming<Target>()
    private var anchorsByTarget: [Target: Anchor] = [:]
    private var pendingShow: Task<Void, Never>?
    private var pendingHide: Task<Void, Never>?

    func pointerEntered(_ target: Target, showDelay: Duration) {
        follow(timing.pointerEntered(target, at: .now, showDelay: showDelay))
    }

    func pointerExited(_ target: Target) {
        follow(timing.pointerExited(target))
    }

    func mouseDown() {
        timing.mouseDown()
        publish()
    }

    func mouseUp() {
        timing.mouseUp()
    }

    func dismiss() {
        timing.dismiss()
        publish()
    }

    func report(_ anchor: Anchor?, of target: Target) {
        anchorsByTarget[target] = anchor
        if target == timing.shownTarget { publish() }
    }

    func reset() {
        pendingShow?.cancel()
        pendingHide?.cancel()
        timing.reset()
        publish()
    }

    private func follow(_ wait: HoverCardTiming<Target>.Wait) {
        publish()
        switch wait {
        case .nothing:
            break
        case .show(let target, let delay):
            pendingShow?.cancel()
            pendingShow = Task { [weak self] in
                try? await Task.sleep(for: delay)
                guard !Task.isCancelled, let self else { return }
                timing.showDelayElapsed(for: target)
                publish()
            }
        case .hide(let delay):
            pendingHide?.cancel()
            pendingHide = Task { [weak self] in
                try? await Task.sleep(for: delay)
                guard !Task.isCancelled, let self else { return }
                timing.hideDelayElapsed(at: .now)
                publish()
            }
        }
    }

    private func publish() {
        let card = timing.shownTarget.flatMap { target in
            anchorsByTarget[target].map { ShownCard(target: target, anchor: $0) }
        }
        if shownCard != card {
            shownCard = card
        }
    }
}
