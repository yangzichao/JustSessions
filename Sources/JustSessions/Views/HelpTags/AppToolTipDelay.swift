import Foundation

enum AppToolTipDelay {
    static let milliseconds = 400

    /// AppKit waits `NSInitialToolTipDelay` milliseconds before any tooltip shows, `.help` included: about 1.5 s
    /// when unset. A registered default still gives way to one the user set with `defaults write -g`.
    static func shorten() {
        UserDefaults.standard.register(defaults: ["NSInitialToolTipDelay": milliseconds])
    }
}
