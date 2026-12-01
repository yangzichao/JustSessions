import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
final class PanelLayoutRenderingFixture {
    let size: CGSize
    private let settings: IsolatedUserDefaults
    private let hostingView: NSHostingView<AnyView>
    private let window: NSWindow

    init(size: CGSize, savedSettings: [String: Any] = [:], content: some View) throws {
        _ = NSApplication.shared
        self.size = size
        settings = try IsolatedUserDefaults()
        for (key, value) in savedSettings { settings.userDefaults.set(value, forKey: key) }
        hostingView = NSHostingView(rootView: AnyView(content.defaultAppStorage(settings.userDefaults)))
        window = NSWindow(
            contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
    }

    func settle() async throws {
        for _ in 0..<4 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    func capture() async throws -> RenderedPanelLayout {
        try await settle()
        let bitmap = try #require(hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds))
        hostingView.cacheDisplay(in: hostingView.bounds, to: bitmap)
        return RenderedPanelLayout(bitmap: bitmap, pointWidth: size.width)
    }

    func save(_ value: Any, forKey key: String) {
        settings.userDefaults.set(value, forKey: key)
    }

    func hitView(at point: CGPoint) -> NSView? {
        hostingView.hitTest(hostingView.convert(point, to: hostingView.superview))
    }

    func close() {
        hostingView.rootView = AnyView(EmptyView())
        window.close()
        settings.removeSuite()
    }
}

struct RenderedPanelLayout {
    let bitmap: NSBitmapImageRep
    let pointWidth: CGFloat

    func colorValue(atX x: CGFloat, y: CGFloat) throws -> UInt32 {
        let pixelsPerPoint = CGFloat(bitmap.pixelsWide) / pointWidth
        let color = try #require(bitmap.colorAt(x: Int(x * pixelsPerPoint), y: Int(y * pixelsPerPoint)))
        return [color.redComponent, color.greenComponent, color.blueComponent].reduce(0) { result, component in
            result << 8 | UInt32((component * 255).rounded())
        }
    }
}

final class AppKitPanelView: NSView {}

struct AppKitPanel: NSViewRepresentable {
    func makeNSView(context: Context) -> AppKitPanelView { AppKitPanelView() }
    func updateNSView(_ nsView: AppKitPanelView, context: Context) {}
}
