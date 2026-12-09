import CoreGraphics

enum OpenCodeBlockRingPath {
    static func make() -> CGPath {
        let ringPath = CGMutablePath()
        ringPath.addRoundedRect(in: CGRect(x: 2.6, y: 1.5, width: 10.8, height: 13), cornerWidth: 1.6, cornerHeight: 1.6)
        ringPath.addRoundedRect(in: CGRect(x: 5.6, y: 4.4, width: 4.8, height: 7.2), cornerWidth: 0.6, cornerHeight: 0.6)
        return ringPath
    }
}
