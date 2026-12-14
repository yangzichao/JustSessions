import CoreGraphics
import Foundation

@MainActor
final class ListScrollPlaceKeeper: EnclosingScrollViewFollower {
    weak var probe: EnclosingScrollViewProbeView?
    let returnsToItsPlace: Bool
    private let recordPlace: (FilesPanelScrollPlace) -> Void
    private var shownFilePath: String?
    private var offsetToRestore: CGFloat?

    init(list: FilesPanelScrollPlaces.Content, places: FilesPanelScrollPlaces, shownFilePath: String?) {
        recordPlace = { places[list] = $0 }
        self.shownFilePath = shownFilePath
        if case .list(let offset, shownFilePath) = places[list] { offsetToRestore = offset }
        returnsToItsPlace = offsetToRestore != nil
    }

    func shownFileChanged(to filePath: String?) {
        shownFilePath = filePath
        offsetToRestore = nil
        recordCurrentPlace()
    }

    func probeWasLaidOut() {
        guard let offsetToRestore, let probe, probe.visibleRange != nil, probe.bounds.height > 0 else { return }
        probe.scroll(toY: offsetToRestore)
        DispatchQueue.main.async { [weak self] in
            self?.offsetToRestore = nil
            self?.recordCurrentPlace()
        }
    }

    func viewportDidChange() {
        if offsetToRestore == nil { recordCurrentPlace() }
    }

    private func recordCurrentPlace() {
        guard let visible = probe?.visibleRange else { return }
        recordPlace(.list(offset: visible.minY, shownFilePath: shownFilePath))
    }
}
