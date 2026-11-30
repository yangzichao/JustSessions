import AppKit
import SwiftUI

struct ProjectFileImageCanvas: View {
    let image: NSImage

    var body: some View {
        Image(nsImage: image)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: image.size.width, maxHeight: image.size.height)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier("filePreview.image")
    }
}
