import CoreGraphics
import Foundation

enum CodexPromptHexagonPath {
    static func make() -> CGPath {
        let promptPath = CGMutablePath()
        promptPath.move(to: CGPoint(x: 4.6, y: 5.6))
        promptPath.addLine(to: CGPoint(x: 7.2, y: 8))
        promptPath.addLine(to: CGPoint(x: 4.6, y: 10.4))
        promptPath.move(to: CGPoint(x: 8.6, y: 10.4))
        promptPath.addLine(to: CGPoint(x: 11.4, y: 10.4))
        let promptOutline = promptPath.copy(strokingWithWidth: 1.7, lineCap: .round, lineJoin: .round, miterLimit: 10)
        return roundedHexagonPath().subtracting(promptOutline, using: .winding)
    }

    private static func roundedHexagonPath() -> CGPath {
        let cornerDistanceFromCenter: CGFloat = 7.6
        let corners = (0..<6).map { cornerIndex in
            let angle = CGFloat(cornerIndex) * .pi / 3 - .pi / 2
            return CGPoint(x: 8 + cornerDistanceFromCenter * cos(angle), y: 8 + cornerDistanceFromCenter * sin(angle))
        }
        let hexagonPath = CGMutablePath()
        hexagonPath.move(to: CGPoint(x: (corners[5].x + corners[0].x) / 2, y: (corners[5].y + corners[0].y) / 2))
        for cornerIndex in corners.indices {
            hexagonPath.addArc(tangent1End: corners[cornerIndex], tangent2End: corners[(cornerIndex + 1) % corners.count], radius: 1.6)
        }
        hexagonPath.closeSubpath()
        return hexagonPath
    }
}
