import Combine
import Foundation

/// The last-activity date text a session row's tooltip shows, as `Date.formatted(date: .abbreviated, time: .shortened)`
/// spells it in the app's language. Formatting builds the text through ICU every time, and scrolling realizes hundreds
/// of rows per screen, so each distinct date is formatted once and kept.
@MainActor
final class SidebarSessionDateText {
    static let shared = SidebarSessionDateText()

    private static let style = Date.FormatStyle(date: .abbreviated, time: .shortened)
    private static let maximumCachedDates = 4_096

    private var locale: Locale?
    private var textsByDate: [Date: String] = [:]
    private var localeOrTimeZoneChanges: AnyCancellable?

    var cachedTextCount: Int { textsByDate.count }

    init(notificationCenter: NotificationCenter = .default) {
        // The style formats with the current locale and time zone, so either changing invalidates every kept text.
        localeOrTimeZoneChanges = notificationCenter.publisher(for: NSLocale.currentLocaleDidChangeNotification)
            .merge(with: notificationCenter.publisher(for: .NSSystemTimeZoneDidChange))
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.textsByDate.removeAll() }
    }

    func text(for date: Date, in locale: Locale) -> String {
        if locale != self.locale {
            self.locale = locale
            textsByDate.removeAll()
        }
        if let text = textsByDate[date] { return text }
        if textsByDate.count >= Self.maximumCachedDates { textsByDate.removeAll() }
        let text = date.formatted(Self.style.locale(locale.withDateSettingsOfThisMac))
        textsByDate[date] = text
        return text
    }
}
