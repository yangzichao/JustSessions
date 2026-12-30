import AppKit
import SwiftUI

/// An AppKit field, because it takes the keyboard before the palette's window shows: keys typed right after ⌘K would
/// otherwise be lost while SwiftUI moves its focus.
struct JumpPaletteField: NSViewRepresentable {
    let model: JumpPaletteModel
    let placeholder: String

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeNSView(context: Context) -> NSTextField {
        let field = JumpPaletteTextField()
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.delegate = context.coordinator
        field.setAccessibilityIdentifier("jumpPalette.field")
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        field.font = .systemFont(ofSize: InterfaceScale.points(15))
        field.placeholderString = placeholder
        field.setAccessibilityLabel(placeholder)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView field: NSTextField, context: Context) -> CGSize? {
        let fittingSize = field.cell?.cellSize ?? field.intrinsicContentSize
        return CGSize(width: proposal.width ?? fittingSize.width, height: fittingSize.height)
    }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        private static let pageLength = 8
        private let model: JumpPaletteModel

        init(model: JumpPaletteModel) {
            self.model = model
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            model.typedText = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.moveUp(_:)): model.moveHighlight(by: -1)
            case #selector(NSResponder.moveDown(_:)): model.moveHighlight(by: 1)
            case #selector(NSResponder.scrollPageUp(_:)), #selector(NSResponder.pageUp(_:)): model.moveHighlight(by: -Self.pageLength)
            case #selector(NSResponder.scrollPageDown(_:)), #selector(NSResponder.pageDown(_:)): model.moveHighlight(by: Self.pageLength)
            case #selector(NSResponder.insertNewline(_:)): model.chooseHighlighted()
            case #selector(NSResponder.cancelOperation(_:)): model.onClose()
            case #selector(NSResponder.insertTab(_:)), #selector(NSResponder.insertBacktab(_:)): break
            default: return false
            }
            return true
        }
    }
}

private final class JumpPaletteTextField: NSTextField {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }
}
