enum KiroCredits {
    static func isInCredits(_ measurement: BorrowedJSONValue) -> Bool {
        measurement["unit"]?.string.map { $0 == "credit" } ?? true
    }
}
