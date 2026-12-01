import SwiftUI

struct FilesPanelSplit<Top: View, Bottom: View>: View {
    let showsBottom: Bool
    let configuration: FilesPanelSplitConfiguration
    let top: Top
    let bottom: Bottom

    @AppStorage private var savedTopFraction: Double
    @State private var draggingTopHeight: CGFloat?

    init(
        showsBottom: Bool, configuration: FilesPanelSplitConfiguration = .listAndDiff, @ViewBuilder top: () -> Top,
        @ViewBuilder bottom: () -> Bottom
    ) {
        self.showsBottom = showsBottom
        self.configuration = configuration
        self.top = top()
        self.bottom = bottom()
        _savedTopFraction = AppStorage(wrappedValue: configuration.defaultTopFraction, configuration.savedTopFractionKey)
    }

    var body: some View {
        GeometryReader { geometry in
            let totalHeight = geometry.size.height
            let maximumTopHeight = max(configuration.minimumTopHeight, totalHeight - configuration.minimumBottomHeight)
            let topHeight = min(
                max((draggingTopHeight ?? CGFloat(savedTopFraction) * totalHeight).rounded(), configuration.minimumTopHeight),
                maximumTopHeight)
            let fitsBoth = totalHeight >= configuration.minimumTopHeight + configuration.minimumBottomHeight
            let showsTop = !showsBottom || fitsBoth

            VStack(spacing: 0) {
                if showsTop {
                    top.frame(height: showsBottom ? topHeight : totalHeight)
                }
                if showsBottom {
                    if showsTop { ThemeDivider() }
                    bottom.frame(maxHeight: .infinity)
                }
            }
            .overlay(alignment: .top) {
                if showsBottom && showsTop {
                    RowResizeHandle(
                        resizedRow: .above,
                        accessibilityLabel: configuration.handleAccessibilityLabel,
                        height: topHeight,
                        minimumHeight: configuration.minimumTopHeight,
                        maximumHeight: maximumTopHeight,
                        onChange: { draggingTopHeight = $0 },
                        onCommit: { newHeight in
                            if totalHeight > 0 { savedTopFraction = Double(newHeight / totalHeight) }
                            draggingTopHeight = nil
                        }
                    )
                    .padding(.top, topHeight - RowResizeHandle.grabAreaHeight / 2)
                }
            }
        }
    }
}
