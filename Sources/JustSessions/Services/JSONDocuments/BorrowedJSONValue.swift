import yyjson

/// Points into its document's memory, which yyjson frees when `JSONDocumentParser.withRoot` returns.
struct BorrowedJSONValue {
    private let pointer: UnsafeMutablePointer<yyjson_val>

    init(_ pointer: UnsafeMutablePointer<yyjson_val>) {
        self.pointer = pointer
    }

    var isObject: Bool { yyjson_is_obj(pointer) }
    var isString: Bool { yyjson_is_str(pointer) }
    var isTrue: Bool { yyjson_is_true(pointer) }
    var integer: Int64? { yyjson_is_int(pointer) ? yyjson_get_sint(pointer) : nil }
    var number: Double? { yyjson_is_num(pointer) ? yyjson_get_num(pointer) : nil }

    var string: String? {
        withUTF8 { String(decoding: $0, as: UTF8.self) }
    }

    func withUTF8<Result>(_ body: (UnsafeRawBufferPointer) -> Result) -> Result? {
        yyjson_get_str(pointer).map { body(UnsafeRawBufferPointer(start: $0, count: yyjson_get_len(pointer))) }
    }

    var strings: [String]? {
        guard let elements else { return nil }
        let strings = elements.compactMap(\.string)
        return strings.count == elements.count ? strings : nil
    }

    var objects: [BorrowedJSONValue]? {
        guard let elements, elements.allSatisfy(\.isObject) else { return nil }
        return elements
    }

    var keys: [String] {
        var iterator = yyjson_obj_iter()
        guard yyjson_obj_iter_init(pointer, &iterator) else { return [] }
        var keys: [String] = []
        while let key = yyjson_obj_iter_next(&iterator) {
            if let key = BorrowedJSONValue(key).string { keys.append(key) }
        }
        return keys
    }

    subscript(key: String) -> BorrowedJSONValue? {
        var key = key
        return key.withUTF8 { utf8 in
            utf8.withMemoryRebound(to: CChar.self) { characters in
                yyjson_obj_getn(pointer, characters.baseAddress, characters.count).map(BorrowedJSONValue.init)
            }
        }
    }

    var elements: [BorrowedJSONValue]? {
        var iterator = yyjson_arr_iter()
        guard yyjson_arr_iter_init(pointer, &iterator) else { return nil }
        var elements: [BorrowedJSONValue] = []
        while let element = yyjson_arr_iter_next(&iterator) { elements.append(BorrowedJSONValue(element)) }
        return elements
    }
}
