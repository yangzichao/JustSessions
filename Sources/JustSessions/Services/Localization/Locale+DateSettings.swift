import Foundation

extension Locale {
    /// The app's language names no region. Where it is also the Mac's language, dates keep the Mac's region and its
    /// 24-hour choice.
    var withDateSettingsOfThisMac: Locale {
        let thisMac = Locale.autoupdatingCurrent
        let isLanguageOfThisMac = language.languageCode == thisMac.language.languageCode && language.script == thisMac.language.script
        return isLanguageOfThisMac ? thisMac : self
    }
}
