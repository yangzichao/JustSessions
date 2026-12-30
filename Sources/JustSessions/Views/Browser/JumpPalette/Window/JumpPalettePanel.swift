import AppKit

final class JumpPalettePanel: NSPanel {
    private static let commandKeysThatClose: Set<String> = ["k", "w", "."]

    var onCommandReturn: () -> Void = {}
    var onClose: () -> Void = {}

    init(contentRect: NSRect) {
        super.init(contentRect: contentRect, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        animationBehavior = .none
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock) == .command else {
            return super.performKeyEquivalent(with: event)
        }
        if event.charactersIgnoringModifiers == "\r" {
            onCommandReturn()
            return true
        }
        if let key = event.charactersIgnoringModifiers?.lowercased(), Self.commandKeysThatClose.contains(key) {
            onClose()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func resignKey() {
        super.resignKey()
        onClose()
    }
}
