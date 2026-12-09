public struct PhoneTabGroup: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let projectName: String
    public let sshDestination: String?
    public let colorIndex: Int
    public let tabs: [PhoneTab]

    public init(id: String, projectName: String, sshDestination: String?, colorIndex: Int, tabs: [PhoneTab]) {
        self.id = id
        self.projectName = projectName
        self.sshDestination = sshDestination
        self.colorIndex = colorIndex
        self.tabs = tabs
    }
}
