import CoreGraphics

enum KiroGhostPath {
    static func make() -> CGPath {
        let ghostPath = CGMutablePath()
        ghostPath.move(to: CGPoint(x: 2.5, y: 14.5))
        ghostPath.addLine(to: CGPoint(x: 2.5, y: 6.5))
        ghostPath.addCurve(to: CGPoint(x: 8, y: 1), control1: CGPoint(x: 2.5, y: 3.5), control2: CGPoint(x: 5, y: 1))
        ghostPath.addCurve(to: CGPoint(x: 13.5, y: 6.5), control1: CGPoint(x: 11, y: 1), control2: CGPoint(x: 13.5, y: 3.5))
        ghostPath.addLine(to: CGPoint(x: 13.5, y: 14.5))
        ghostPath.addLine(to: CGPoint(x: 10.75, y: 12.5))
        ghostPath.addLine(to: CGPoint(x: 8, y: 14.5))
        ghostPath.addLine(to: CGPoint(x: 5.25, y: 12.5))
        ghostPath.closeSubpath()
        ghostPath.addEllipse(in: CGRect(x: 5, y: 6, width: 2, height: 2.75))
        ghostPath.addEllipse(in: CGRect(x: 9, y: 6, width: 2, height: 2.75))
        return ghostPath
    }
}
