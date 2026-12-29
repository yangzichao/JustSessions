struct UsageAmountsBySubject {
    private var positions: [UsageSubject: Int] = [:]
    private(set) var rows: [UsageBreakdownRow] = []

    mutating func position(of subject: UsageSubject) -> Int {
        if let position = positions[subject] { return position }
        positions[subject] = rows.count
        rows.append(UsageBreakdownRow(subject: subject, amounts: UsageAmounts()))
        return rows.count - 1
    }

    mutating func add(_ added: UsageAmounts, at position: Int) {
        rows[position].amounts += added
    }
}
