/// `CSI < button ; column ; row M`, where button 35 is movement with no button down, plus 4, 8, or 16 for each modifier.
enum MouseMovementReport {
    private static let start = Array("\u{1B}[<".utf8)
    private static let movementWithoutButton = 35
    private static let modifierBits = 4 | 8 | 16
    private static let end = UInt8(ascii: "M")

    /// An engine may write several reports at once.
    static func isAll(of input: [UInt8]) -> Bool {
        guard input.last == end else { return false }
        return input.dropLast().split(separator: end, omittingEmptySubsequences: false).allSatisfy(isMovement)
    }

    private static func isMovement(_ reportWithoutItsEnd: ArraySlice<UInt8>) -> Bool {
        guard reportWithoutItsEnd.starts(with: start) else { return false }
        let numbers = reportWithoutItsEnd.dropFirst(start.count).split(separator: UInt8(ascii: ";"), omittingEmptySubsequences: false)
            .map { Int(String(decoding: $0, as: UTF8.self)) }
        guard numbers.count == 3, !numbers.contains(nil), let button = numbers[0] else { return false }
        return button & ~modifierBits == movementWithoutButton
    }
}
