import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct ProjectFileImageCanvasTests {
    private let paneSide = 300

    @Test func aWideImageShrinksToFitThePane() throws {
        let rendered = try render(redImage(width: 1200, height: 300))

        #expect(try isRed(rendered, x: 20, y: 150))
        #expect(try isRed(rendered, x: 280, y: 150))
        #expect(try !isRed(rendered, x: 150, y: 100))
        #expect(try !isRed(rendered, x: 150, y: 200))
    }

    @Test func aSmallImageIsNotEnlarged() throws {
        let rendered = try render(redImage(width: 24, height: 24))

        #expect(try isRed(rendered, x: 150, y: 150))
        #expect(try !isRed(rendered, x: 150 + 20, y: 150))
        #expect(try !isRed(rendered, x: 150, y: 150 + 20))
    }

    private func redImage(width: Int, height: Int) throws -> NSImage {
        let svg = """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="\(height)">\
            <rect width="\(width)" height="\(height)" fill="#ff0000"/></svg>
            """
        return try #require(NSImage(data: Data(svg.utf8)))
    }

    private func render(_ image: NSImage) throws -> NSBitmapImageRep {
        let renderer = ImageRenderer(
            content: ProjectFileImageCanvas(image: image)
                .frame(width: CGFloat(paneSide), height: CGFloat(paneSide))
                .background(Color.white))
        renderer.scale = 1
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
    }

    private func isRed(_ bitmap: NSBitmapImageRep, x: Int, y: Int) throws -> Bool {
        let color = try #require(bitmap.colorAt(x: x, y: y))
        return color.redComponent > 0.8 && color.greenComponent < 0.3
    }
}
