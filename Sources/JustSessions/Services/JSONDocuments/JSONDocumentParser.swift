import Foundation
import yyjson

enum JSONDocumentParser {
    static func withRoot<Result>(of json: Data, _ body: (BorrowedJSONValue) throws -> Result) rethrows -> Result? {
        try json.withUnsafeBytes { bytes in
            guard let characters = bytes.bindMemory(to: CChar.self).baseAddress,
                let document = yyjson_read(characters, bytes.count, YYJSON_READ_NOFLAG)
            else { return nil }
            defer { yyjson_doc_free(document) }
            return try yyjson_doc_get_root(document).map { try body(BorrowedJSONValue($0)) }
        }
    }
}
