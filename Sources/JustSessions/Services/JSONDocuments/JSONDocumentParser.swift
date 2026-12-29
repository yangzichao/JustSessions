import Foundation
import yyjson

enum JSONDocumentParser {
    static func withRoot<Result>(of json: Data, _ body: (BorrowedJSONValue) throws -> Result) rethrows -> Result? {
        try json.withUnsafeBytes { try withRoot(of: $0, body) }
    }

    static func withRoot<Result>(of json: UnsafeRawBufferPointer, _ body: (BorrowedJSONValue) throws -> Result) rethrows -> Result? {
        guard let characters = json.bindMemory(to: CChar.self).baseAddress,
            let document = yyjson_read(characters, json.count, YYJSON_READ_NOFLAG)
        else { return nil }
        defer { yyjson_doc_free(document) }
        return try yyjson_doc_get_root(document).map { try body(BorrowedJSONValue($0)) }
    }
}
