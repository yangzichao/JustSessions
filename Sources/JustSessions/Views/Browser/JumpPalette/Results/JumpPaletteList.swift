import SwiftUI

struct JumpPaletteList: View {
    let model: JumpPaletteModel

    private var sections: [JumpPaletteResults.Section] { model.results.sections }

    private var contentHeight: CGFloat {
        sections.reduce(2 * JumpPaletteMetrics.listPadding) { height, section in
            height + (section.kind.title == nil ? 0 : JumpPaletteMetrics.sectionHeaderHeight)
                + CGFloat(section.items.count) * JumpPaletteMetrics.rowHeight
        }
    }

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections) { section in
                        if let title = section.kind.title {
                            Text(title)
                                .font(ThemeFont.fieldLabel)
                                .foregroundStyle(ThemePalette.secondaryText)
                                .padding(.horizontal, 8)
                                .frame(height: JumpPaletteMetrics.sectionHeaderHeight, alignment: .bottomLeading)
                                .accessibilityAddTraits(.isHeader)
                                .id(section.kind)
                        }
                        ForEach(section.items) { item in
                            JumpPaletteRow(item: item, isHighlighted: item.target == model.highlightedTarget) { model.choose(item) }
                                .id(item.target)
                        }
                    }
                }
                .padding(JumpPaletteMetrics.listPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(contentHeight, JumpPaletteMetrics.greatestListHeight))
            .onChange(of: model.highlightedTarget) { _, target in
                if target == model.results.items.first?.target, let firstSection = sections.first, firstSection.kind.title != nil {
                    scrollProxy.scrollTo(firstSection.kind)
                } else if let target {
                    scrollProxy.scrollTo(target)
                }
            }
        }
    }
}

extension JumpPaletteResults.Section.Kind {
    fileprivate var title: LocalizedStringKey? {
        switch self {
        case .waitingForYou: "Waiting for you"
        case .openTabs: "Open tabs"
        case .recentSessions: "Recent sessions"
        case .matches: nil
        }
    }
}
