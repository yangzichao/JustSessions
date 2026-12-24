import AppKit

/// Ghostty frees a surface's graphics memory when it is hidden, but its layer still draws at every new size, which takes
/// the memory back for as long as the tab stays hidden, and a hidden tab resizes with its window.
extension GhosttyTabTerminalView {
    func drawNewSizesOnlyWhileShown() {
        guard terminalSurface != nil, let layer else { return }
        layer.needsDisplayOnBoundsChange = isShownInWorkspace
        guard isShownInWorkspace, hasNewSizeToDrawOnceShown else { return }
        hasNewSizeToDrawOnceShown = false
        layer.setNeedsDisplay()
    }

    func drawAnyNewSizeBeforeHiding() {
        guard terminalSurface != nil, isShownInWorkspace else { return }
        layer?.displayIfNeeded()
    }
}
