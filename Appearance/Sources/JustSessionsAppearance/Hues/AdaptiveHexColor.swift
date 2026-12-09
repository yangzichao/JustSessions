public struct AdaptiveHexColor: Equatable, Sendable {
    public let light: UInt32
    public let dark: UInt32

    public init(light: UInt32, dark: UInt32) {
        self.light = light
        self.dark = dark
    }

    public func value(isDark: Bool) -> UInt32 {
        isDark ? dark : light
    }
}
