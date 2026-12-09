import JustSessionsAppearance
import SwiftUI

struct ProviderIconView: View {
    let brand: ProviderBrand
    let size: CGFloat

    var body: some View {
        switch brand.icon {
        case .systemSymbol(let symbolName):
            Image(systemName: symbolName)
                .font(.system(size: size * 0.9, weight: .bold))
                .frame(width: size, height: size)
        case .drawing(let drawing):
            ProviderIconShape(drawing: drawing)
                .fill(style: FillStyle(eoFill: true))
                .frame(width: size, height: size)
        }
    }
}

struct ProviderIconShape: Shape {
    let drawing: ProviderIconDrawing

    func path(in rect: CGRect) -> Path {
        let scale = CGAffineTransform(
            scaleX: rect.width / ProviderIconDrawing.canvasSide, y: rect.height / ProviderIconDrawing.canvasSide)
        return Path(drawing.evenOddPath).applying(scale.concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY)))
    }
}
