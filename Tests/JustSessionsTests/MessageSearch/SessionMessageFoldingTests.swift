import Foundation
import Testing

@testable import JustSessions

struct SessionMessageFoldingTests {
    @Test func everyASCIICharacterFoldsAsFoundationFoldsIt() {
        let text = String(String.UnicodeScalarView((0..<128).map { Unicode.Scalar(UInt8($0)) }))
        expectFoldsAsFoundationDoes(text)
        for scalar in text.unicodeScalars { expectFoldsAsFoundationDoes(String(scalar)) }
    }

    @Test(arguments: ["", "Café ☕️ 修好了", "İstanbul ıI", "STRASSE Straße", "\u{212A}elvin", "Mixed ASCII\u{301} text"])
    func otherTextFoldsAsFoundationFoldsIt(_ text: String) {
        expectFoldsAsFoundationDoes(text)
    }

    @Test func foldedTextIsAddedAfterWhatIsThere() {
        var bytes = Data("KEPT ".utf8)
        SessionMessageFolding.append("Added", to: &bytes)
        SessionMessageFolding.append(" É", to: &bytes)
        #expect(bytes == Data("KEPT added e".utf8))
    }

    private func expectFoldsAsFoundationDoes(_ text: String) {
        var bytes = Data()
        SessionMessageFolding.append(text, to: &bytes)
        #expect(
            bytes == Data(text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).utf8), "\(text.debugDescription)")
    }
}
