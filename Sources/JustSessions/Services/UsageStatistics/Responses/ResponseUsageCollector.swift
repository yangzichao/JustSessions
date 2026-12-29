struct ResponseUsageCollector {
    private(set) var responses: [ResponseUsage] = []
    private var positionsByKey: [Int64: Int] = [:]

    mutating func add(_ response: ResponseUsage) {
        guard !response.isEmpty else { return }
        if let position = positionsByKey[response.key] {
            responses[position] = responses[position].merged(with: response)
        } else {
            positionsByKey[response.key] = responses.count
            responses.append(response)
        }
    }
}
