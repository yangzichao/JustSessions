import Foundation

extension SessionHost {
    func localizedName(in locale: Locale) -> String {
        sshDestination ?? AppLocalization.string("This Mac", in: locale)
    }

    func nameInSentence(in locale: Locale = AppLocalization.chosenLocale) -> String {
        sshDestination ?? AppLocalization.string("this Mac", in: locale)
    }
}
