import AppKit

extension NSWindow {
    /// macOS leaves a window above the normal level out of Mission Control, ⌘`, and full screen unless its behavior
    /// asks for them.
    func setAboveOtherApps(_ isAboveOtherApps: Bool) {
        if isAboveOtherApps {
            level = .floating
            collectionBehavior.formUnion([.managed, .participatesInCycle, .fullScreenPrimary, .canJoinAllSpaces])
        } else {
            level = .normal
            collectionBehavior.remove(.canJoinAllSpaces)
        }
    }
}
