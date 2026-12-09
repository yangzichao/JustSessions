import JustSessionsAppearance
import Testing

@testable import JustSessions

struct DiffColorTests {
    @Test func hunkHeadersAreReadableOnTheirTint() {
        for theme in AppTheme.allCases {
            for isDark in [false, true] {
                let diffColors = theme.colors(isDark: isDark).diffHexColors
                let ratio = ThemeColorContrast.ratio(diffColors.hunkText, diffColors.hunkLineSurface)
                #expect(ratio >= 4.5, "\(theme) dark=\(isDark): \(ratio)")
            }
        }
    }

    @Test func lineNumbersAreReadableOnThePageAndOnAddedAndRemovedLines() {
        for theme in AppTheme.allCases {
            for isDark in [false, true] {
                let colors = theme.colors(isDark: isDark)
                for surface in [colors.contentSurface, colors.diffHexColors.addedLineSurface, colors.diffHexColors.removedLineSurface] {
                    let ratio = ThemeColorContrast.ratio(colors.lineNumberText, surface)
                    #expect(ratio >= 4.5, "\(theme) dark=\(isDark) on \(String(surface, radix: 16)): \(ratio)")
                }
            }
        }
    }

    @Test func addedLinesAreGreenerThanThePageRemovedRedderAndHunksBluer() {
        func channel(_ hexValue: UInt32, shift: UInt32) -> Int { Int((hexValue >> shift) & 0xFF) }
        func greenOverRed(_ hexValue: UInt32) -> Int { channel(hexValue, shift: 8) - channel(hexValue, shift: 16) }
        func blueOverRed(_ hexValue: UInt32) -> Int { channel(hexValue, shift: 0) - channel(hexValue, shift: 16) }
        for theme in AppTheme.allCases {
            for isDark in [false, true] {
                let colors = theme.colors(isDark: isDark)
                let page = colors.contentSurface
                let diffColors = colors.diffHexColors
                #expect(greenOverRed(diffColors.addedLineSurface) > greenOverRed(page), "\(theme) dark=\(isDark)")
                #expect(greenOverRed(diffColors.removedLineSurface) < greenOverRed(page), "\(theme) dark=\(isDark)")
                #expect(blueOverRed(diffColors.hunkLineSurface) > blueOverRed(page), "\(theme) dark=\(isDark)")
            }
        }
    }
}
