import Foundation

struct HoverCardTiming<Target: Hashable> {
    static var showWithoutDelayWindow: Duration { .milliseconds(300) }
    static var hideDelay: Duration { .milliseconds(100) }

    enum Wait: Equatable {
        case nothing
        case show(Target, after: Duration)
        case hide(after: Duration)
    }

    private(set) var shownTarget: Target?
    private(set) var hoveredTarget: Target?
    private var dismissedTarget: Target?
    private var isMouseDown = false
    private var lastHiddenAt: ContinuousClock.Instant?

    mutating func pointerEntered(_ target: Target, at now: ContinuousClock.Instant, showDelay: Duration) -> Wait {
        hoveredTarget = target
        if isMouseDown { dismissedTarget = target }
        guard dismissedTarget != target else { return .nothing }
        let hidJustNow = lastHiddenAt.map { now - $0 <= Self.showWithoutDelayWindow } ?? false
        if shownTarget != nil || hidJustNow {
            shownTarget = target
            return .nothing
        }
        return .show(target, after: showDelay)
    }

    mutating func pointerExited(_ target: Target) -> Wait {
        if dismissedTarget == target { dismissedTarget = nil }
        guard hoveredTarget == target else { return .nothing }
        hoveredTarget = nil
        return shownTarget == nil ? .nothing : .hide(after: Self.hideDelay)
    }

    mutating func showDelayElapsed(for target: Target) {
        guard hoveredTarget == target, dismissedTarget != target, !isMouseDown else { return }
        shownTarget = target
    }

    mutating func hideDelayElapsed(at now: ContinuousClock.Instant) {
        guard hoveredTarget == nil, shownTarget != nil else { return }
        shownTarget = nil
        lastHiddenAt = now
    }

    mutating func dismiss() {
        dismissedTarget = hoveredTarget
        shownTarget = nil
        lastHiddenAt = nil
    }

    mutating func mouseDown() {
        isMouseDown = true
        dismiss()
    }

    mutating func mouseUp() {
        isMouseDown = false
    }

    mutating func reset() {
        self = HoverCardTiming()
    }
}
