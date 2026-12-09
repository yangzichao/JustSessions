import SwiftUI
import UIKit

struct WorkingSpinner: View {
    static let secondsPerTurn = 0.9
    static let side: CGFloat = 10

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        WorkingSpinnerArc(turns: !reduceMotion)
            .frame(width: Self.side, height: Self.side)
    }
}

private struct WorkingSpinnerArc: UIViewRepresentable {
    let turns: Bool

    func makeUIView(context: Context) -> WorkingSpinnerArcView {
        WorkingSpinnerArcView()
    }

    func updateUIView(_ view: WorkingSpinnerArcView, context: Context) {
        view.turns = turns
    }
}

final class WorkingSpinnerArcView: UIView {
    private static let rotationKey = "turn"

    var turns = true {
        didSet { if turns != oldValue { updateRotation() } }
    }

    private let arcLayer = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.addSublayer(arcLayer)
        arcLayer.fillColor = nil
        arcLayer.lineWidth = 1.8
        arcLayer.lineCap = .round
        arcLayer.strokeStart = 0
        arcLayer.strokeEnd = 0.72
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _: UITraitCollection) in
            view.updateStrokeColor()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = min(bounds.width, bounds.height)
        arcLayer.frame = CGRect(x: (bounds.width - side) / 2, y: (bounds.height - side) / 2, width: side, height: side)
        arcLayer.path = UIBezierPath(ovalIn: CGRect(origin: .zero, size: arcLayer.frame.size).insetBy(dx: 0.9, dy: 0.9)).cgPath
        updateStrokeColor()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateRotation()
    }

    private func updateStrokeColor() {
        arcLayer.strokeColor = ThemePalette.live.uiColor.resolvedColor(with: traitCollection).cgColor
    }

    private func updateRotation() {
        arcLayer.removeAnimation(forKey: Self.rotationKey)
        guard turns, window != nil else { return }
        let rotation = CABasicAnimation(keyPath: "transform.rotation.z")
        rotation.fromValue = 0
        rotation.toValue = 2 * Double.pi
        rotation.duration = WorkingSpinner.secondsPerTurn
        rotation.repeatCount = .infinity
        rotation.isRemovedOnCompletion = false
        arcLayer.add(rotation, forKey: Self.rotationKey)
    }
}
