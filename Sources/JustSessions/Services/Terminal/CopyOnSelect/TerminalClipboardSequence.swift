import Foundation

/// What follows `OSC 52 ;`, as SwiftTerm reads it: a selection's name, then `?` or Base64 text.
enum TerminalClipboardSequence: Equatable {
    case read(selectionName: String)
    case write(Data)

    init?(_ bytes: ArraySlice<UInt8>) {
        guard let separator = bytes.firstIndex(of: UInt8(ascii: ";")) else { return nil }
        let payload = bytes[(separator + 1)...]
        if payload.elementsEqual("?".utf8) {
            let selectionName = String(decoding: bytes[..<separator], as: UTF8.self)
            self = .read(selectionName: selectionName.isEmpty ? "c" : selectionName)
        } else if let content = Data(base64Encoded: Data(payload)) {
            self = .write(content)
        } else {
            return nil
        }
    }
}
