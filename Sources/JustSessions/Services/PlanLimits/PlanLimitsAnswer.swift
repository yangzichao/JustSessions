enum PlanLimitsAnswer: Equatable, Sendable {
    case limits(PlanLimits)
    /// The CLI is signed out, uses an API key, or is too old to tell.
    case noPlanLimits
    case noAnswer
}
