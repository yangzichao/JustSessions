import Foundation
import Testing

@testable import JustSessions

@MainActor
struct SidebarSessionDateTextTests {
    @Test func spellsDatesExactlyAsTheRowFormattedThem() {
        let cache = SidebarSessionDateText()
        for secondsAgo: TimeInterval in [0, 61.5, 3_600, 90_000, 400 * 24 * 3_600] {
            let date = Date.now.addingTimeInterval(-secondsAgo)
            #expect(cache.text(for: date, in: .autoupdatingCurrent) == date.formatted(date: .abbreviated, time: .shortened))
        }
    }

    @Test func repeatsOfTheSameDateGetTheSameText() {
        let cache = SidebarSessionDateText()
        let date = Date.now
        #expect(cache.text(for: date, in: .autoupdatingCurrent) == cache.text(for: date, in: .autoupdatingCurrent))
    }

    @Test func followsTheAppLanguageWhenItIsNotTheLanguageOfThisMac() {
        let cache = SidebarSessionDateText()
        let date = Date(timeIntervalSince1970: 1_790_337_600)
        let inEnglish = cache.text(for: date, in: Locale(identifier: "en"))
        let inChinese = cache.text(for: date, in: Locale(identifier: "zh-Hans"))
        #expect(inEnglish.contains("Sep"))
        #expect(inChinese.contains("2026年9月"))
        #expect(cache.text(for: date, in: Locale(identifier: "en")) == inEnglish)
    }

    @Test(arguments: [NSLocale.currentLocaleDidChangeNotification, .NSSystemTimeZoneDidChange])
    func aLocaleOrTimeZoneChangeDropsEveryKeptText(notification: Notification.Name) async throws {
        let notificationCenter = NotificationCenter()
        let cache = SidebarSessionDateText(notificationCenter: notificationCenter)
        _ = cache.text(for: .now, in: .autoupdatingCurrent)
        #expect(cache.cachedTextCount == 1)

        notificationCenter.post(name: notification, object: nil)

        try await expectEventually { cache.cachedTextCount == 0 }
        #expect(cache.cachedTextCount == 0)
    }
}
