import SwiftUI

struct ResizableSidebarLayout<Sidebar: View, Detail: View>: View {
    let isSidebarHidden: Bool
    private let detailContentMinimumWidth: CGFloat
    let sidebar: Sidebar
    let detail: Detail

    private let narrowestDetailWidth: CGFloat = 600
    private let dividerWidth: CGFloat = 1
    private let minimumSidebarWidthAtDefaultInterfaceSize: CGFloat = 200
    private let narrowestWindowWithSidebar: CGFloat = 940

    @AppStorage("conversationSidebarWidth") private var savedSidebarWidthAtDefaultInterfaceSize = 248.0
    @State private var draggingSidebarWidth: CGFloat?

    init(
        isSidebarHidden: Bool,
        detailNeedsAtLeast detailContentMinimumWidth: CGFloat = 0,
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder detail: () -> Detail
    ) {
        self.isSidebarHidden = isSidebarHidden
        self.detailContentMinimumWidth = detailContentMinimumWidth
        self.sidebar = sidebar()
        self.detail = detail()
    }

    private var sidebarScaleNeverBelowDefaultSize: CGFloat {
        max(InterfaceScale.factor, CGFloat(InterfaceSizeStore.defaultScale))
    }

    private var minimumDetailWidth: CGFloat {
        max(narrowestDetailWidth, detailContentMinimumWidth)
    }

    private var minimumSidebarWidth: CGFloat {
        minimumSidebarWidthAtDefaultInterfaceSize * sidebarScaleNeverBelowDefaultSize
    }

    var body: some View {
        GeometryReader { geometry in
            let maximumSidebarWidth = max(minimumSidebarWidth, geometry.size.width - minimumDetailWidth - dividerWidth)
            let savedSidebarWidth = CGFloat(savedSidebarWidthAtDefaultInterfaceSize) * sidebarScaleNeverBelowDefaultSize
            let sidebarWidth = min(
                max((draggingSidebarWidth ?? savedSidebarWidth).rounded(), minimumSidebarWidth),
                maximumSidebarWidth
            ).rounded(.down)

            HStack(spacing: 0) {
                sidebar
                    .frame(width: sidebarWidth)
                    .frame(width: isSidebarHidden ? 0 : sidebarWidth, alignment: .trailing)
                    .opacity(isSidebarHidden ? 0 : 1)
                    .disabled(isSidebarHidden)
                    .accessibilityHidden(isSidebarHidden)

                if !isSidebarHidden {
                    Rectangle()
                        .fill(ThemePalette.hairline)
                        .background(ThemePalette.contentSurface)
                        .frame(width: dividerWidth)
                        .ignoresSafeArea(edges: .top)
                }

                detail.frame(minWidth: minimumDetailWidth, maxWidth: .infinity)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .overlay(alignment: .topLeading) {
                if !isSidebarHidden {
                    ColumnResizeHandle(
                        resizedColumn: .leading,
                        accessibilityLabel: "Sidebar width",
                        width: sidebarWidth,
                        minimumWidth: minimumSidebarWidth,
                        maximumWidth: maximumSidebarWidth,
                        onChange: { draggingSidebarWidth = $0 },
                        onCommit: { newWidth in
                            savedSidebarWidthAtDefaultInterfaceSize = Double(newWidth / sidebarScaleNeverBelowDefaultSize)
                            draggingSidebarWidth = nil
                        }
                    )
                    .padding(.leading, sidebarWidth)
                }
            }
        }
        .frame(
            minWidth: isSidebarHidden
                ? minimumDetailWidth
                : max(narrowestWindowWithSidebar, minimumSidebarWidth + dividerWidth + minimumDetailWidth),
            minHeight: 550)
    }
}
