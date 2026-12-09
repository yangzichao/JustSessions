import Foundation
import JustSessionsAppearance
import SyntaxTint
import Testing

@testable import JustSessions

struct SyntaxColorTests {
    @Test func everySyntaxColorIsReadableOnThePreviewCodeBlocksAndDiffLines() {
        for theme in AppTheme.allCases {
            for isDark in [false, true] {
                let colors = theme.colors(isDark: isDark)
                for kind in SyntaxTokenKind.allCases {
                    guard let syntaxColor = colors.syntaxHexColors[kind] else {
                        Issue.record("\(theme) dark=\(isDark) has no \(kind) color")
                        continue
                    }
                    let diffLines = [colors.diffHexColors.addedLineSurface, colors.diffHexColors.removedLineSurface]
                    for surface in [colors.contentSurface, colors.raisedSurface] + diffLines {
                        let ratio = ThemeColorContrast.ratio(syntaxColor, surface)
                        #expect(ratio >= 4.5, "\(theme) dark=\(isDark) \(kind) on \(String(surface, radix: 16)): \(ratio)")
                    }
                }
            }
        }
    }

    @Test func theMainKindsLookDifferentInEveryTheme() {
        let mainKinds: [SyntaxTokenKind] = [.comment, .keyword, .string, .number, .type, .function]
        for theme in AppTheme.allCases {
            for isDark in [false, true] {
                let colors = theme.colors(isDark: isDark)
                for (index, kind) in mainKinds.enumerated() {
                    for otherKind in mainKinds[(index + 1)...] {
                        let distance = perceptualDistance(colors.syntaxHexColors[kind] ?? 0, colors.syntaxHexColors[otherKind] ?? 0)
                        #expect(distance >= minimumDistance, "\(theme) dark=\(isDark) \(kind) and \(otherKind): \(distance)")
                    }
                }
            }
        }
    }

    private let minimumDistance = 0.05

    private func perceptualDistance(_ first: UInt32, _ second: UInt32) -> Double {
        let firstColor = OKLabColor(hexValue: first)
        let secondColor = OKLabColor(hexValue: second)
        let lightness = firstColor.lightness - secondColor.lightness
        let greenRed = firstColor.greenRed - secondColor.greenRed
        let blueYellow = firstColor.blueYellow - secondColor.blueYellow
        return (lightness * lightness + greenRed * greenRed + blueYellow * blueYellow).squareRoot()
    }
}
