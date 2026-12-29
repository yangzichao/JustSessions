extension BorrowedJSONValue {
    func tokenCount(_ key: String) -> Int64 {
        guard let value = self[key] else { return 0 }
        return max(0, value.integer ?? value.number.flatMap { Int64(exactly: $0.rounded()) } ?? 0)
    }
}
