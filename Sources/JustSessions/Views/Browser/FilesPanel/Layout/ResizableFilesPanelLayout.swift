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
    @State private var dockDrag: FilesPanelDockDrag

    init(
        isPanelShown: Bool, isPanelExpanded: Bool = false, dockDrag: FilesPanelDockDrag = FilesPanelDockDrag(),
        @ViewBuilder content: () -> Content, @ViewBuilder panel: () -> Panel
    ) {
        self.isPanelShown = isPanelShown
        self.isPanelExpanded = isPanelExpanded
        _dockDrag = State(initialValue: dockDrag)
        self.content = content()
        self.panel = panel()
    }

    private var scaleNeverBelowDefaultSize: CGFloat {
        max(InterfaceScale.factor, CGFloat(InterfaceSizeStore.defaultScale))
    }

    var body: some View {
        GeometryReader { geometry in
            let sizeRange = sizeRange(at: position, in: geometry.size)
            let panelSize = sizeRange.size(for: draggingPanelSize ?? savedPanelSize(at: position))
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
                                .environment(\.filesPanelDockDrag, dockDrag)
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
                .overlay(alignment: .topLeading) {
                    ZStack(alignment: .topLeading) {
                        if let target = dockDrag.target {
                            FilesPanelDropAreaMark(frame: dockArea(at: target, in: geometry.size))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .animation(TabBarDragMetrics.slideAnimation, value: dockDrag.target)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    dockDrag.area = frame
                }
        }
    }

    private func dockArea(at target: FilesPanelPosition, in areaSize: CGSize) -> CGRect {
        let size = sizeRange(at: target, in: areaSize).size(for: savedPanelSize(at: target))
        switch target {
        case .right: return CGRect(x: areaSize.width - size, y: 0, width: size, height: areaSize.height)
        case .bottom: return CGRect(x: 0, y: areaSize.height - size, width: areaSize.width, height: size)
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

    private func savedPanelSize(at position: FilesPanelPosition) -> CGFloat {
        let savedSize = position == .right ? savedPanelWidthAtDefaultInterfaceSize : savedPanelHeightAtDefaultInterfaceSize
        return CGFloat(savedSize) * scaleNeverBelowDefaultSize
    }

    private func sizeRange(at position: FilesPanelPosition, in areaSize: CGSize) -> FilesPanelSizeRange {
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
