import Foundation
import Testing

@testable import JustSessions

struct JSONDocumentParserTests {
    @Test(
        arguments: [
            #"{"text":"plain"}"#, "{\"text\":\"line end\"}\n", "{\"text\":\"line end\"}\r\n", #"{"text":"first","text":"second"}"#,
            #"{"text":"\ud83d\ude00 a\/b \u0000 \uffff"}"#, #"{"text":"cut emoji \ud83d"}"#, #"{"text":"cut emoji \ude00"}"#,
            "{\"text\":\"raw \u{01} control\"}", "{\"text\":\"raw \t tab\"}", #"{"text":"x","number":1e999}"#,
            #"{"text":"x","number":123456789012345678901234567890}"#, #"{"text":"x","number":012}"#, #"{"text":"x","number":NaN}"#,
            #"{"text":"x"} more"#, #"{"text":"x""#, #"{"text":"x"#, #"["text"]"#, #""text""#, "null", "", " ", #"{"text":7}"#,
            #"{"text":null}"#,
        ])
    func readsWhatFoundationReads(_ json: String) {
        expectSameText(in: Data(json.utf8))
    }

    @Test(arguments: [[0xFF], [0xE4, 0xB8], [0xC0, 0x80], [0xED, 0xA0, 0xBD]] as [[UInt8]])
    func turnsDownInvalidUTF8AsFoundationDoes(_ invalidBytes: [UInt8]) {
        let json = Data(#"{"text":"a"#.utf8) + invalidBytes + Data(#"b"}"#.utf8)
        #expect(Self.text(in: json) == nil)
        expectSameText(in: json)
    }

    @Test func readsASliceOfALargerBuffer() {
        let buffer = Data(#"{"text":"before"}{"text":"after"}"#.utf8)
        #expect(Self.text(in: buffer[17...]) == "after")
    }

    private func expectSameText(in json: Data) {
        let foundationObject = try? JSONSerialization.jsonObject(with: json, options: .fragmentsAllowed) as? [String: Any]
        #expect(Self.text(in: json) == foundationObject?["text"] as? String)
    }

    private static func text(in json: Data) -> String? {
        JSONDocumentParser.withRoot(of: json) { $0["text"]?.string } ?? nil
    }
}
