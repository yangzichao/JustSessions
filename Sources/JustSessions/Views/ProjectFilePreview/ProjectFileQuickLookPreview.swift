import Quartz
import SwiftUI

struct ProjectFileQuickLookPreview: NSViewRepresentable {
    let fileURL: URL
    let readCount: Int

    final class Coordinator {
        var drawnReadCount = 0
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> QLPreviewView {
        let previewView = QLPreviewView(frame: .zero, style: .normal) ?? QLPreviewView()
        previewView.autostarts = true
        previewView.shouldCloseWithWindow = false
        previewView.previewItem = fileURL as NSURL
        previewView.setAccessibilityIdentifier("filePreview.quickLook")
        context.coordinator.drawnReadCount = readCount
        return previewView
    }

    func updateNSView(_ previewView: QLPreviewView, context: Context) {
        if (previewView.previewItem as? NSURL) as URL? != fileURL {
            previewView.previewItem = fileURL as NSURL
        } else if context.coordinator.drawnReadCount != readCount {
            previewView.refreshPreviewItem()
        }
        context.coordinator.drawnReadCount = readCount
    }

    static func dismantleNSView(_ previewView: QLPreviewView, coordinator: Coordinator) {
        previewView.close()
    }
}
