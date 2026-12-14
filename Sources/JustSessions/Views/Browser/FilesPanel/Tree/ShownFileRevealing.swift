import SwiftUI

struct ShownFileRevealing: ViewModifier {
    let shownFilePath: String?
    let isShownFileListed: Bool
    let scrollPlaceKeeper: ListScrollPlaceKeeper?

    @State private var revealsAfterTheListResizes = false

    func body(content: Content) -> some View {
        ScrollViewReader { scrollProxy in
            content
                .onAppear {
                    if scrollPlaceKeeper?.returnsToItsPlace != true { reveal(shownFilePath, with: scrollProxy) }
                }
                .onChange(of: isShownFileListed) { _, isListed in
                    if isListed { reveal(shownFilePath, with: scrollProxy) }
                }
                .onChange(of: shownFilePath) { previousPath, shownPath in
                    scrollPlaceKeeper?.shownFileChanged(to: shownPath)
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
    func revealsShownFile(
        _ shownFilePath: String?, isListed: Bool = true, unlessReturningToThePlaceIn scrollPlaceKeeper: ListScrollPlaceKeeper? = nil
    ) -> some View {
        modifier(
            ShownFileRevealing(shownFilePath: shownFilePath, isShownFileListed: isListed, scrollPlaceKeeper: scrollPlaceKeeper))
    }
}
