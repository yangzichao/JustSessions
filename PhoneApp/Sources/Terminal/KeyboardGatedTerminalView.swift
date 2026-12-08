import SwiftTerm
import UIKit

final class KeyboardGatedTerminalView: TerminalView {
    var allowsKeyboard = true

    override var canBecomeFirstResponder: Bool {
        allowsKeyboard && super.canBecomeFirstResponder
    }
}
