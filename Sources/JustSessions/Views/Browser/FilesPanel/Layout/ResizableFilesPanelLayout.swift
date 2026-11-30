import SwiftUI

struct ResizableFilesPanelLayout<Content: View, Panel: View>: View {
    let isPanelShown: Bool
    let content: Content
    let panel: Panel

    private let minimumContentWidth: CGFloat = 400
    private let dividerWidth: CGFloat = 1
    private let minimumPanelWidthAtDefaultInterfaceSize: CGFloat = 260
    private let maximumPanelWidthAtDefaultInterfaceSize: CGFloat = 760

    @AppStorage("filesPanelWidth") private var savedPanelWidthAtDefaultInterfaceSize = 360.0
    @State private var draggingPanelWidth: CGFloat?

    init(isPanelShown: Bool, @ViewBuilder content: () -> Content, @ViewBuilder panel: () -> Panel) {
        self.isPanelShown = isPanelShown
        self.content = content()
        self.panel = panel()
    }

    var body: some View {
        GeometryReader { geometry in
            let scaleNeverBelowDefaultSize = max(InterfaceScale.factor, CGFloat(InterfaceSizeStore.defaultScale))
            let minimumPanelWidth = minimumPanelWidthAtDefaultInterfaceSize * scaleNeverBelowDefaultSize
            let maximumPanelWidth = max(
                minimumPanelWidth,
                min(
                    maximumPanelWidthAtDefaultInterfaceSize * scaleNeverBelowDefaultSize,
                    geometry.size.width - minimumContentWidth - dividerWidth)
            )
            let savedPanelWidth = CGFloat(savedPanelWidthAtDefaultInterfaceSize) * scaleNeverBelowDefaultSize
            let panelWidth = min(max((draggingPanelWidth ?? savedPanelWidth).rounded(), minimumPanelWidth), maximumPanelWidth)
                .rounded(.down)

            HStack(spacing: 0) {
                content.frame(maxWidth: .infinity)

                if isPanelShown {
                    Rectangle()
                        .fill(ThemePalette.hairline)
                        .frame(width: dividerWidth)
                        .ignoresSafeArea(edges: .top)
                    panel.frame(width: panelWidth)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .overlay(alignment: .topTrailing) {
                if isPanelShown {
                    ColumnResizeHandle(
                        resizedColumn: .trailing,
                        accessibilityLabel: "Files panel width",
                        width: panelWidth,
                        minimumWidth: minimumPanelWidth,
                        maximumWidth: maximumPanelWidth,
                        onChange: { draggingPanelWidth = $0 },
                        onCommit: { newWidth in
                            savedPanelWidthAtDefaultInterfaceSize = Double(newWidth / scaleNeverBelowDefaultSize)
                            draggingPanelWidth = nil
                        }
                    )
                    .padding(.trailing, panelWidth - ColumnResizeHandle.grabAreaWidth)
                }
            }
        }
    }
}
