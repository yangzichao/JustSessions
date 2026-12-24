import Foundation

enum SessionMessageFolding {
    static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    static func append(_ text: String, to bytes: inout Data) {
        var text = text
        let isASCII = text.withUTF8 { utf8 in
            guard utf8.reduce(0, |) < 0x80 else { return false }
            let start = bytes.count
            bytes.append(contentsOf: utf8)
            bytes.withUnsafeMutableBytes { lowercaseASCII($0[start...]) }
            return true
        }
        if !isASCII { bytes.append(contentsOf: folded(text).utf8) }
    }

    private static func lowercaseASCII(_ bytes: Slice<UnsafeMutableRawBufferPointer>) {
        let bytes = UnsafeMutableRawBufferPointer(rebasing: bytes)
        for index in bytes.indices {
            let byte = bytes[index]
            bytes[index] = byte &- UInt8(ascii: "A") < 26 ? byte | 0x20 : byte
        }
    }
}
