import SwiftUI

struct ShownFileRevealing: ViewModifier {
    let shownFilePath: String?

    @State private var revealsAfterTheListResizes = false

    func body(content: Content) -> some View {
        ScrollViewReader { scrollProxy in
            content
                .onChange(of: shownFilePath) { previousPath, shownPath in
                    revealsAfterTheListResizes = previousPath == nil && shownPath != nil
                    reveal(shownPath, with: scrollProxy)
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { _ in
                    guard revealsAfterTheListResizes else { return }
                    revealsAfterTheListResizes = false
                    reveal(shownFilePath, with: scrollProxy)
                }
        }
    }

    private func reveal(_ filePath: String?, with scrollProxy: ScrollViewProxy) {
        guard let filePath else { return }
        scrollProxy.scrollTo(filePath)
    }
}

extension View {
    func revealsShownFile(_ shownFilePath: String?) -> some View {
        modifier(ShownFileRevealing(shownFilePath: shownFilePath))
    }
}
