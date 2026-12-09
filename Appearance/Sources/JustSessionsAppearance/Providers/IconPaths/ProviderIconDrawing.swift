import CoreGraphics

public enum ProviderIconDrawing: Equatable, Sendable {
    case codexPromptHexagon
    case kiroGhost
    case openCodeBlockRing

    public static let canvasSide: CGFloat = 16

    public var evenOddPath: CGPath {
        switch self {
        case .codexPromptHexagon: CodexPromptHexagonPath.make()
        case .kiroGhost: KiroGhostPath.make()
        case .openCodeBlockRing: OpenCodeBlockRingPath.make()
        }
    }
}
