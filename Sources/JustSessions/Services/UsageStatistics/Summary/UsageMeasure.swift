enum UsageMeasure: String, CaseIterable, Identifiable, Sendable {
    case cost
    case tokens

    var id: Self { self }
}
