import AppKit

extension NSTextView {
    var textLength: Int { textStorage?.length ?? 0 }
}
