public struct PhoneTabLayout: Codable, Equatable, Sendable {
    public let windows: [PhoneTabWindow]

    public init(windows: [PhoneTabWindow]) {
        self.windows = windows
    }
}

public struct PhoneTabWindow: Codable, Equatable, Sendable {
    public let groups: [PhoneTabGroup]
    public let selectedTabID: String?

    public init(groups: [PhoneTabGroup], selectedTabID: String?) {
        self.groups = groups
        self.selectedTabID = selectedTabID
    }
}
