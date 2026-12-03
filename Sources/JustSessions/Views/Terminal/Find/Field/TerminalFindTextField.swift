import AppKit

final class TerminalFindTextField: NSTextField {
    var onKeyboardChange: ((_ hasKeyboard: Bool) -> Void)?
    private(set) var hasKeyboard = false
    private var takesKeyboardInWindow = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateHasKeyboard()
        if takesKeyboardInWindow, window != nil { takeKeyboard() }
    }

    override func becomeFirstResponder() -> Bool {
        let didBecome = super.becomeFirstResponder()
        updateHasKeyboard()
        return didBecome
    }

    override func textDidEndEditing(_ notification: Notification) {
        super.textDidEndEditing(notification)
        updateHasKeyboard()
    }

    func takeKeyboard() {
        guard let window else {
            takesKeyboardInWindow = true
            return
        }
        takesKeyboardInWindow = false
        if !hasKeyboard { window.makeFirstResponder(self) }
    }

    private func updateHasKeyboard() {
        let isEditingHere = currentEditor().map { $0 === window?.firstResponder } ?? false
        guard isEditingHere != hasKeyboard else { return }
        hasKeyboard = isEditingHere
        onKeyboardChange?(isEditingHere)
    }
}
