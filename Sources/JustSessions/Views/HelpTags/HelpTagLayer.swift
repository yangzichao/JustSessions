import SwiftUI

extension View {
    func helpTagLayer() -> some View {
        modifier(HelpTagLayer())
    }
}

private struct HelpTagLayer: ViewModifier {
    @StateObject private var controller = HelpTagController()

    func body(content: Content) -> some View {
        content
            .environment(\.helpTags, controller)
            .overlay { HelpTagOverlay(controller: controller) }
            .background(HoverCardEventWatcher(handler: controller))
    }
}
