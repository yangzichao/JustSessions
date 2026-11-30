import SwiftUI

struct FilesPanelSplit<Tree: View, Preview: View>: View {
    let showsPreview: Bool
    let tree: Tree
    let preview: Preview

    private static var minimumTreeHeight: CGFloat { InterfaceScale.points(96) }
    private static var minimumPreviewHeight: CGFloat { InterfaceScale.points(160) }

    @AppStorage("filesPanelTreeFraction") private var savedTreeFraction = 0.4
    @State private var draggingTreeHeight: CGFloat?

    init(showsPreview: Bool, @ViewBuilder tree: () -> Tree, @ViewBuilder preview: () -> Preview) {
        self.showsPreview = showsPreview
        self.tree = tree()
        self.preview = preview()
    }

    var body: some View {
        GeometryReader { geometry in
            let totalHeight = geometry.size.height
            let maximumTreeHeight = max(Self.minimumTreeHeight, totalHeight - Self.minimumPreviewHeight)
            let treeHeight = min(
                max((draggingTreeHeight ?? CGFloat(savedTreeFraction) * totalHeight).rounded(), Self.minimumTreeHeight),
                maximumTreeHeight)

            VStack(spacing: 0) {
                tree.frame(height: showsPreview ? treeHeight : totalHeight)
                if showsPreview {
                    ThemeDivider()
                    preview.frame(maxHeight: .infinity)
                }
            }
            .overlay(alignment: .top) {
                if showsPreview {
                    FilesPanelSplitHandle(
                        treeHeight: treeHeight,
                        minimumTreeHeight: Self.minimumTreeHeight,
                        maximumTreeHeight: maximumTreeHeight,
                        onChange: { draggingTreeHeight = $0 },
                        onCommit: { newHeight in
                            if totalHeight > 0 { savedTreeFraction = Double(newHeight / totalHeight) }
                            draggingTreeHeight = nil
                        }
                    )
                    .padding(.top, treeHeight - FilesPanelSplitHandle.grabAreaHeight / 2)
                }
            }
        }
    }
}
