import AppKit
import SwiftUI

struct EnclosingScrollViewProbe: NSViewRepresentable {
    let follower: any EnclosingScrollViewFollower

    func makeNSView(context: Context) -> EnclosingScrollViewProbeView { EnclosingScrollViewProbeView(follower: follower) }

    func updateNSView(_ view: EnclosingScrollViewProbeView, context: Context) {}
}

final class EnclosingScrollViewProbeView: NSView {
    private let follower: any EnclosingScrollViewFollower
    private var viewportObservations: [any NSObjectProtocol] = []

    init(follower: any EnclosingScrollViewFollower) {
        self.follower = follower
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        for observation in viewportObservations { NotificationCenter.default.removeObserver(observation) }
        viewportObservations = []
        guard window != nil, let clipView = enclosingScrollView?.contentView else { return }
        follower.probe = self
        needsLayout = true
        clipView.postsBoundsChangedNotifications = true
        clipView.postsFrameChangedNotifications = true
        viewportObservations = [NSView.boundsDidChangeNotification, NSView.frameDidChangeNotification].map { name in
            NotificationCenter.default.addObserver(forName: name, object: clipView, queue: nil) { [weak self] _ in
                MainActor.assumeIsolated { self?.follower.viewportDidChange() }
            }
        }
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        follower.probeWasLaidOut()
    }

    var visibleRange: (minY: CGFloat, maxY: CGFloat)? {
        guard window != nil, let clipView = enclosingScrollView?.contentView, clipView.bounds.height > 0 else { return nil }
        let visibleBounds = convert(clipView.bounds, from: clipView)
        return (visibleBounds.minY, visibleBounds.maxY)
    }

    func scroll(toY y: CGFloat) {
        guard let scrollView = enclosingScrollView else { return }
        let clipView = scrollView.contentView
        var proposedBounds = clipView.bounds
        proposedBounds.origin.y = convert(NSPoint(x: 0, y: y), to: clipView).y
        let origin = clipView.constrainBoundsRect(proposedBounds).origin
        guard abs(origin.y - clipView.bounds.minY) > 0.25 else { return }
        clipView.scroll(to: NSPoint(x: clipView.bounds.minX, y: origin.y))
        scrollView.reflectScrolledClipView(clipView)
    }

    func layOutNow() {
        window?.contentView?.layoutSubtreeIfNeeded()
    }
}
