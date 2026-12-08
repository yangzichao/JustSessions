import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

struct PairingQRCodeImage: View {
    let text: String

    var body: some View {
        if let image = Self.makeImage(from: text) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(.card))
        }
    }

    // A QR code needs a light margin 4 modules wide to scan; the generator adds 1, in white whatever the theme.
    private static let addedQuietZoneModules: CGFloat = 3

    private static func makeImage(from text: String) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let code = filter.outputImage else { return nil }
        let extent = code.extent.insetBy(dx: -addedQuietZoneModules, dy: -addedQuietZoneModules)
        let codeWithQuietZone = code.composited(over: CIImage(color: CIColor(red: 1, green: 1, blue: 1)).cropped(to: extent))
        return CIContext().createCGImage(codeWithQuietZone, from: extent)
    }
}
