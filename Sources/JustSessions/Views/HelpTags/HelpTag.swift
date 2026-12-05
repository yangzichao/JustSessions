import SwiftUI

extension View {
    func helpTag(_ text: LocalizedStringKey) -> some View {
        helpTag(Text(text))
    }

    func helpTag(_ text: Text) -> some View {
        modifier(HelpTagShowing(text: text))
    }
}

private struct HelpTagShowing: ViewModifier {
    let text: Text
    @Environment(\.helpTags) private var helpTags
    @State private var id = UUID()
    @State private var frame: CGRect?

    func body(content: Content) -> some View {
        if let helpTags {
            content
                .accessibilityHint(text)
                .onHover { isInside in
                    if isInside {
                        helpTags.pointerEntered(id, showDelay: HelpTagMetrics.showDelay)
                    } else {
                        helpTags.pointerExited(id)
                    }
                }
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .global)
                } action: { newFrame in
                    frame = newFrame
                    helpTags.report(HelpTagAnchor(frame: newFrame, text: text), of: id)
                }
                .onChange(of: text) { _, newText in
                    helpTags.report(frame.map { HelpTagAnchor(frame: $0, text: newText) }, of: id)
                }
                .onDisappear {
                    helpTags.pointerExited(id)
                    helpTags.report(nil, of: id)
                }
        } else {
            content.help(text)
        }
    }
}
