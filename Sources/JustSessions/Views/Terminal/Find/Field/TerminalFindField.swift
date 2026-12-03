import AppKit
import SwiftUI

/// SwiftUI's focus bridge can make a `TextField` first responder again while it is editing, during another window's
/// layout, and leave its window with no first responder. This AppKit field takes the keyboard once per request.
struct TerminalFindField: NSViewRepresentable {
    let findState: TerminalFindState
    let placeholder: String
    let pointSize: CGFloat
    let textColor: NSColor

    func makeCoordinator() -> Coordinator { Coordinator(findState: findState) }

    func makeNSView(context: Context) -> TerminalFindTextField {
        let field = TerminalFindTextField()
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.delegate = context.coordinator
        field.setAccessibilityIdentifier("terminal.find-field")
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.onKeyboardChange = { [findState] hasKeyboard in findState.isFieldFocused = hasKeyboard }
        context.coordinator.appliedFocusRevision = findState.focusRevision
        takeKeyboardAfterThisUpdate(field)
        return field
    }

    func updateNSView(_ field: TerminalFindTextField, context: Context) {
        context.coordinator.findState = findState
        field.font = .systemFont(ofSize: pointSize)
        field.textColor = textColor
        field.placeholderString = placeholder
        field.setAccessibilityLabel(placeholder)
        if field.stringValue != findState.query, !context.coordinator.isComposing(in: field) {
            field.stringValue = findState.query
        }
        if context.coordinator.appliedFocusRevision != findState.focusRevision {
            context.coordinator.appliedFocusRevision = findState.focusRevision
            takeKeyboardAfterThisUpdate(field)
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView field: TerminalFindTextField, context: Context) -> CGSize? {
        let fittingSize = field.cell?.cellSize ?? field.intrinsicContentSize
        return CGSize(width: proposal.width ?? fittingSize.width, height: fittingSize.height)
    }

    private func takeKeyboardAfterThisUpdate(_ field: TerminalFindTextField) {
        DispatchQueue.main.async { [weak field] in field?.takeKeyboard() }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        var findState: TerminalFindState
        var appliedFocusRevision = 0

        init(findState: TerminalFindState) {
            self.findState = findState
        }

        func isComposing(in field: NSTextField) -> Bool {
            (field.currentEditor() as? NSTextView)?.hasMarkedText() ?? false
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            findState.query = field.stringValue
        }
    }
}
