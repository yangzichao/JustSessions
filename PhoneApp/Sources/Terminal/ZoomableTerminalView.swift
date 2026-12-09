import JustSessionsAppearance
import JustSessionsPhoneProtocol
import SwiftTerm
import UIKit

final class ZoomableTerminalView: UIView, UIScrollViewDelegate {
    static let baseFont = UIFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    private static let maximumZoomScale: CGFloat = 2.5
    private static let minimumColumns = 20
    private static let minimumRows = 5

    let terminalView = KeyboardGatedTerminalView(frame: .zero, font: ZoomableTerminalView.baseFont)
    var onNaturalSizeChange: ((PhoneTerminalSize) -> Void)?
    private let scrollView = UIScrollView()
    private var remoteSize: PhoneTerminalSize?
    private var lastNaturalSize: PhoneTerminalSize?
    private var lastLaidOutBoundsSize: CGSize = .zero
    private var cellSize: CGSize = .zero

    init() {
        super.init(frame: .zero)
        backgroundColor = ThemePalette.contentSurface.uiColor
        scrollView.delegate = self
        scrollView.bouncesZoom = true
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.backgroundColor = ThemePalette.contentSurface.uiColor
        addSubview(scrollView)
        terminalView.isScrollEnabled = false
        scrollView.addSubview(terminalView)
        applyTheme()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ZoomableTerminalView, _) in
            view.applyTheme()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.frame = bounds
        guard bounds.size != lastLaidOutBoundsSize, bounds.width > 0, bounds.height > 0 else { return }
        lastLaidOutBoundsSize = bounds.size
        if cellSize == .zero { cellSize = TerminalCellMetrics.cellSize(for: Self.baseFont, displayScale: traitCollection.displayScale) }
        let naturalSize = PhoneTerminalSize(
            columns: max(Self.minimumColumns, Int(bounds.width / cellSize.width)),
            rows: max(Self.minimumRows, Int(bounds.height / cellSize.height)))
        if let remoteSize {
            layoutTerminal(for: remoteSize)
        } else {
            layoutTerminal(for: naturalSize)
        }
        if naturalSize != lastNaturalSize {
            lastNaturalSize = naturalSize
            onNaturalSizeChange?(naturalSize)
        }
    }

    func apply(remoteSize: PhoneTerminalSize) {
        guard remoteSize != self.remoteSize else { return }
        self.remoteSize = remoteSize
        guard cellSize != .zero else { return }
        layoutTerminal(for: remoteSize)
    }

    private func applyTheme() {
        TerminalThemeStyling.apply(
            PhoneTheme.colors(isDark: traitCollection.userInterfaceStyle == .dark).terminalPalette, to: terminalView)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        terminalView
    }

    func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
        updateRenderingScale()
    }

    private func layoutTerminal(for size: PhoneTerminalSize) {
        scrollView.zoomScale = 1
        let terminalSize = CGSize(
            width: CGFloat(size.columns) * cellSize.width + cellSize.width / 2,
            height: CGFloat(size.rows) * cellSize.height + cellSize.height / 2)
        terminalView.frame = CGRect(origin: .zero, size: terminalSize)
        scrollView.contentSize = terminalSize
        let fitScale = min(1, bounds.width / terminalSize.width)
        scrollView.minimumZoomScale = fitScale
        scrollView.maximumZoomScale = max(Self.maximumZoomScale, fitScale)
        scrollView.zoomScale = fitScale
        updateRenderingScale()
    }

    private func updateRenderingScale() {
        let displayScale = traitCollection.displayScale
        terminalView.contentScaleFactor = displayScale * min(max(scrollView.zoomScale, 1), 1.5)
        terminalView.setNeedsDisplay()
    }
}
