import SwiftUI

struct ThemeButtonMetrics {
    let controlSize: ControlSize

    private var isLarge: Bool { controlSize == .large || controlSize == .extraLarge }
    private var isCompact: Bool { controlSize == .mini || controlSize == .small }

    var shape: RoundedRectangle { RoundedRectangle(isLarge ? .panel : .card) }
    var font: Font { isLarge ? .headline : .subheadline }
    var horizontalPadding: CGFloat { isLarge ? 18 : 14 }
    var minimumHeight: CGFloat { isCompact ? 32 : isLarge ? 50 : 40 }
}
