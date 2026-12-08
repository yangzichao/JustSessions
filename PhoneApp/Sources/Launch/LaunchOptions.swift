#if DEBUG
    import Foundation

    enum LaunchOptions {
        static var pairingLink: URL? {
            UserDefaults.standard.string(forKey: "pairingLink").flatMap(URL.init(string:))
        }

        static var sessionToOpen: String? {
            UserDefaults.standard.string(forKey: "openSession")
        }

        static var opensTerminal: Bool {
            UserDefaults.standard.string(forKey: "sessionTab") == "terminal"
        }

        static var showsSettings: Bool {
            UserDefaults.standard.bool(forKey: "showSettings")
        }

        static var skipsNotificationPrompt: Bool {
            UserDefaults.standard.bool(forKey: "skipNotificationPrompt")
        }

        static var resetsPairing: Bool {
            UserDefaults.standard.bool(forKey: "resetPairing")
        }
    }
#endif
