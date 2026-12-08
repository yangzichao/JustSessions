import SwiftUI

@main
struct JustSessionsPhoneApp: App {
    @UIApplicationDelegateAdaptor(PhoneAppDelegate.self) private var appDelegate
    @State private var appModel = PhoneAppModel()

    var body: some Scene {
        WindowGroup {
            AppRootView(appModel: appModel)
        }
    }
}
