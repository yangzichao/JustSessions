import SwiftUI

struct FilesPanelSplit<First: View, Second: View>: View {
    let showsSecond: Bool
    let configuration: FilesPanelSplitConfiguration
    let first: First
    let second: Second

    @Environment(\.filesPanelPosition) private var position
    @AppStorage private var savedStackedFirstFraction: Double
    @AppStorage private var savedSideBySideFirstFraction: Double
    @State private var draggingFirstSize: CGFloat?

    init(
        showsSecond: Bool, configuration: FilesPanelSplitConfiguration = .listAndDiff, @ViewBuilder first: () -> First,
        @ViewBuilder second: () -> Second
    ) {
        self.showsSecond = showsSecond
        self.configuration = configuration
        self.first = first()
        self.second = second()
        _savedStackedFirstFraction = AppStorage(
            wrappedValue: configuration.stacked.defaultFirstFraction, configuration.stacked.savedFirstFractionKey)
        _savedSideBySideFirstFraction = AppStorage(
            wrappedValue: configuration.sideBySide.defaultFirstFraction, configuration.sideBySide.savedFirstFractionKey)
    }

    var body: some View {
        GeometryReader { geometry in
            let axis = position.splitAxis
            let isStacked = axis == .vertical
            let arrangement = configuration.arrangement(along: axis)
            let totalSize = isStacked ? geometry.size.height : geometry.size.width
            let savedFirstFraction = isStacked ? savedStackedFirstFraction : savedSideBySideFirstFraction
            let maximumFirstSize = max(arrangement.minimumFirstSize, totalSize - arrangement.minimumSecondSize)
            let firstSize = min(
                max((draggingFirstSize ?? CGFloat(savedFirstFraction) * totalSize).rounded(), arrangement.minimumFirstSize),
                maximumFirstSize)
            let fitsBoth = totalSize >= arrangement.minimumFirstSize + arrangement.minimumSecondSize
            let showsFirst = !showsSecond || fitsBoth
            let firstLength = showsSecond ? firstSize : totalSize
            let stack = isStacked ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))

            stack {
                if showsFirst {
                    first.frame(width: isStacked ? nil : firstLength, height: isStacked ? firstLength : nil)
                }
                if showsSecond {
                    if showsFirst {
                        Rectangle()
                            .fill(ThemePalette.hairline)
                            .frame(width: isStacked ? nil : 1, height: isStacked ? 1 : nil)
                    }
                    second.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .overlay(alignment: isStacked ? .top : .leading) {
                if showsSecond && showsFirst {
                    resizeHandle(
                        isStacked: isStacked, arrangement: arrangement, firstSize: firstSize, maximumFirstSize: maximumFirstSize,
                        totalSize: totalSize)
                }
            }
        }
    }

    @ViewBuilder
    private func resizeHandle(
        isStacked: Bool, arrangement: FilesPanelSplitConfiguration.Arrangement, firstSize: CGFloat, maximumFirstSize: CGFloat,
        totalSize: CGFloat
    ) -> some View {
        let commit = { (newSize: CGFloat) in
            if totalSize > 0 {
                let fraction = Double(newSize / totalSize)
                if isStacked { savedStackedFirstFraction = fraction } else { savedSideBySideFirstFraction = fraction }
            }
            draggingFirstSize = nil
        }
        if isStacked {
            RowResizeHandle(
                resizedRow: .above, accessibilityLabel: arrangement.handleAccessibilityLabel, height: firstSize,
                minimumHeight: arrangement.minimumFirstSize, maximumHeight: maximumFirstSize,
                onChange: { draggingFirstSize = $0 }, onCommit: commit
            )
            .padding(.top, firstSize - RowResizeHandle.grabAreaHeight / 2)
        } else {
            ColumnResizeHandle(
                resizedColumn: .leading, accessibilityLabel: arrangement.handleAccessibilityLabel, width: firstSize,
                minimumWidth: arrangement.minimumFirstSize, maximumWidth: maximumFirstSize,
                onChange: { draggingFirstSize = $0 }, onCommit: commit
            )
            .padding(.leading, firstSize - ColumnResizeHandle.grabAreaWidth / 2)
        }
    }
}
