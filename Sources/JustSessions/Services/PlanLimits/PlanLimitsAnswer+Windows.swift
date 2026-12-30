extension PlanLimitsAnswer {
    init(windows: [PlanLimits.Window]) {
        self = windows.isEmpty ? .noPlanLimits : .limits(PlanLimits(windows: windows))
    }
}
