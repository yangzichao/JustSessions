import SwiftUI

struct ResizableFilesPanelLayout<Content: View, Panel: View>: View {
    let isPanelShown: Bool
    var isPanelExpanded = false
    let content: Content
    let panel: Panel

    private let minimumContentWidth: CGFloat = 400
    private let dividerWidth: CGFloat = 1
    private let minimumPanelWidthAtDefaultInterfaceSize: CGFloat = 260
    private let maximumPanelWidthAtDefaultInterfaceSize: CGFloat = 760

    @AppStorage("filesPanelWidth") private var savedPanelWidthAtDefaultInterfaceSize = 360.0
    @State private var draggingPanelWidth: CGFloat?

    init(
        isPanelShown: Bool, isPanelExpanded: Bool = false, @ViewBuilder content: () -> Content, @ViewBuilder panel: () -> Panel
    ) {
        self.isPanelShown = isPanelShown
        self.isPanelExpanded = isPanelExpanded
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

            let coversContent = isPanelShown && isPanelExpanded

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.trailing, isPanelShown ? panelWidth + dividerWidth : 0)
                .allowsHitTesting(!coversContent)
                .accessibilityHidden(coversContent)
                .overlay(alignment: .trailing) {
                    if isPanelShown {
                        HStack(spacing: 0) {
                            if !coversContent {
                                Rectangle()
                                    .fill(ThemePalette.hairline)
                                    .frame(width: dividerWidth)
                                    .ignoresSafeArea(edges: .top)
                            }
                            panel.frame(maxWidth: .infinity)
                        }
                        .frame(width: coversContent ? geometry.size.width : panelWidth + dividerWidth)
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .overlay(alignment: .topTrailing) {
                    if isPanelShown, !coversContent {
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
