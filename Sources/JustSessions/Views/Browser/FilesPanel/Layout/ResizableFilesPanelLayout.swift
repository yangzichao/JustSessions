import SwiftUI

struct ResizableFilesPanelLayout<Content: View, Panel: View>: View {
    let isPanelShown: Bool
    var isPanelExpanded = false
    let content: Content
    let panel: Panel

    private let minimumContentWidth: CGFloat = 400
    private let minimumContentHeight: CGFloat = 200
    private let dividerThickness: CGFloat = 1
    private let minimumPanelWidthAtDefaultInterfaceSize: CGFloat = 260
    private let maximumPanelWidthAtDefaultInterfaceSize: CGFloat = 760
    private let minimumPanelHeightAtDefaultInterfaceSize: CGFloat = 200

    @AppStorage(FilesPanelPosition.userDefaultsKey) private var position = FilesPanelPosition.right
    @AppStorage("filesPanelWidth") private var savedPanelWidthAtDefaultInterfaceSize = 360.0
    @AppStorage("filesPanelHeight") private var savedPanelHeightAtDefaultInterfaceSize = 300.0
    @State private var draggingPanelSize: CGFloat?

    init(
        isPanelShown: Bool, isPanelExpanded: Bool = false, @ViewBuilder content: () -> Content, @ViewBuilder panel: () -> Panel
    ) {
        self.isPanelShown = isPanelShown
        self.isPanelExpanded = isPanelExpanded
        self.content = content()
        self.panel = panel()
    }

    private var scaleNeverBelowDefaultSize: CGFloat {
        max(InterfaceScale.factor, CGFloat(InterfaceSizeStore.defaultScale))
    }

    var body: some View {
        GeometryReader { geometry in
            let sizeRange = sizeRange(in: geometry.size)
            let panelSize = sizeRange.size(for: draggingPanelSize ?? savedPanelSize)
            let coversContent = isPanelShown && isPanelExpanded
            let isAtRight = position == .right

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(isAtRight ? .trailing : .bottom, isPanelShown ? panelSize + dividerThickness : 0)
                .allowsHitTesting(!coversContent)
                .accessibilityHidden(coversContent)
                .overlay(alignment: isAtRight ? .trailing : .bottom) {
                    if isPanelShown {
                        let stack = isAtRight ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                        stack {
                            if !coversContent {
                                Rectangle()
                                    .fill(ThemePalette.hairline)
                                    .frame(width: isAtRight ? dividerThickness : nil, height: isAtRight ? nil : dividerThickness)
                            }
                            panel
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .environment(\.filesPanelPosition, position)
                        }
                        .frame(
                            width: isAtRight ? (coversContent ? geometry.size.width : panelSize + dividerThickness) : nil,
                            height: isAtRight ? nil : (coversContent ? geometry.size.height : panelSize + dividerThickness))
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .overlay(alignment: isAtRight ? .topTrailing : .bottom) {
                    if isPanelShown, !coversContent {
                        resizeHandle(panelSize: panelSize, sizeRange: sizeRange)
                    }
                }
        }
    }

    @ViewBuilder
    private func resizeHandle(panelSize: CGFloat, sizeRange: FilesPanelSizeRange) -> some View {
        switch position {
        case .right:
            ColumnResizeHandle(
                resizedColumn: .trailing,
                accessibilityLabel: "Files panel width",
                width: panelSize,
                minimumWidth: sizeRange.minimum,
                maximumWidth: sizeRange.maximum,
                onChange: { draggingPanelSize = $0 },
                onCommit: commitPanelSize
            )
            .padding(.trailing, panelSize - ColumnResizeHandle.grabAreaWidth)
        case .bottom:
            RowResizeHandle(
                resizedRow: .below,
                accessibilityLabel: "Files panel height",
                height: panelSize,
                minimumHeight: sizeRange.minimum,
                maximumHeight: sizeRange.maximum,
                onChange: { draggingPanelSize = $0 },
                onCommit: commitPanelSize
            )
            .padding(.bottom, panelSize - RowResizeHandle.grabAreaHeight / 2)
        }
    }

    private var savedPanelSize: CGFloat {
        let savedSize = position == .right ? savedPanelWidthAtDefaultInterfaceSize : savedPanelHeightAtDefaultInterfaceSize
        return CGFloat(savedSize) * scaleNeverBelowDefaultSize
    }

    private func sizeRange(in areaSize: CGSize) -> FilesPanelSizeRange {
        switch position {
        case .right:
            FilesPanelSizeRange(
                minimum: minimumPanelWidthAtDefaultInterfaceSize * scaleNeverBelowDefaultSize,
                preferredMaximum: maximumPanelWidthAtDefaultInterfaceSize * scaleNeverBelowDefaultSize,
                available: areaSize.width - minimumContentWidth - dividerThickness)
        case .bottom:
            FilesPanelSizeRange(
                minimum: minimumPanelHeightAtDefaultInterfaceSize * scaleNeverBelowDefaultSize,
                preferredMaximum: .infinity,
                available: areaSize.height - minimumContentHeight - dividerThickness)
        }
    }

    private func commitPanelSize(_ newSize: CGFloat) {
        let sizeAtDefaultInterfaceSize = Double(newSize / scaleNeverBelowDefaultSize)
        switch position {
        case .right: savedPanelWidthAtDefaultInterfaceSize = sizeAtDefaultInterfaceSize
        case .bottom: savedPanelHeightAtDefaultInterfaceSize = sizeAtDefaultInterfaceSize
        }
        draggingPanelSize = nil
    }
}
