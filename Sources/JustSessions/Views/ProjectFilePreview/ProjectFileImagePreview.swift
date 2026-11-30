import AppKit
import SwiftUI

struct ProjectFileImagePreview: View {
    private struct ReadKey: Equatable {
        let fileURL: URL
        let readCount: Int
    }

    private enum LoadedImage {
        case drawable(NSImage)
        case unreadable
    }

    let fileURL: URL
    let readCount: Int

    @State private var loadedImage: LoadedImage?

    var body: some View {
        Group {
            switch loadedImage {
            case .drawable(let image):
                ProjectFileImageCanvas(image: image)
            case .unreadable:
                ProjectFileQuickLookPreview(fileURL: fileURL, readCount: readCount)
            case nil:
                ProgressView().controlSize(.small)
            }
        }
        .task(id: ReadKey(fileURL: fileURL, readCount: readCount)) { await readImage() }
    }

    private func readImage() async {
        let fileURL = fileURL
        let data = try? await ProjectFileBackgroundWork.run { try Data(contentsOf: fileURL) }
        guard !Task.isCancelled else { return }
        if let data, let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 {
            loadedImage = .drawable(image)
        } else {
            loadedImage = .unreadable
        }
    }
}
