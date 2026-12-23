import Foundation
import Testing

@testable import JustSessions

struct BorrowedJSONValueTests {
    @Test func aValueReadsOnlyAsItsOwnType() {
        read(#"{"object":{},"text":"true","yes":true,"no":false,"one":1,"nothing":null}"#) { root in
            #expect(root.isObject)
            #expect(root["object"]?.isObject == true)
            #expect(root["object"]?.string == nil)
            #expect(root["text"]?.isString == true)
            #expect(root["text"]?.isTrue == false)
            #expect(root["yes"]?.isTrue == true)
            #expect(root["no"]?.isTrue == false)
            #expect(root["one"]?.isTrue == false)
            #expect(root["one"]?.string == nil)
            #expect(root["nothing"]?.isObject == false)
            #expect(root["missing"] == nil)
            #expect(root["text"]?["missing"] == nil)
        }
    }

    @Test func aListReadsAsStringsOrObjectsOnlyWhenEveryElementIsOne() {
        read(#"{"words":["a","b"],"parts":[{"n":"1"},{"n":"2"}],"mixed":["a",{}],"empty":[],"text":"a"}"#) { root in
            #expect(root["words"]?.strings == ["a", "b"])
            #expect(root["words"]?.objects == nil)
            #expect(root["parts"]?.objects?.map { $0["n"]?.string } == ["1", "2"])
            #expect(root["parts"]?.strings == nil)
            #expect(root["mixed"]?.strings == nil)
            #expect(root["mixed"]?.objects == nil)
            #expect(root["empty"]?.strings == [])
            #expect(root["text"]?.strings == nil)
        }
    }

    @Test func keysAreFoundByTheirWholeText() {
        read(#"{"":"empty","名字":"中文","isCompactSummary":"long key","is":"short key","a\"b":"escaped"}"#) { root in
            #expect(root.keys == ["", "名字", "isCompactSummary", "is", "a\"b"])
            #expect(root[""]?.string == "empty")
            #expect(root["名字"]?.string == "中文")
            #expect(root["isCompactSummary"]?.string == "long key")
            #expect(root["is"]?.string == "short key")
            #expect(root["a\"b"]?.string == "escaped")
            #expect(root["isCompact"] == nil)
            #expect(root["is"]?.keys == [])
        }
    }

    private func read(_ json: String, _ body: (BorrowedJSONValue) -> Void) {
        #expect(JSONDocumentParser.withRoot(of: Data(json.utf8), body) != nil)
    }
}
