import AppKit
import IOSurface
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct GhosttyTabHiddenDrawingTests {
    private static let newSize = NSSize(width: 800, height: 520)

    @Test func aHiddenTabDrawsItsNewSizeOnceItIsShown() async throws {
        let fixture = try await shownFixture()
        defer { fixture.tearDown() }
        let layer = try #require(fixture.view.layer)
        fixture.view.setWorkspaceActive(false)

        fixture.view.setFrameSize(Self.newSize)
        #expect(!layer.needsDisplay())
        #expect(try drawnSize(of: fixture) != sizeInPixels(of: fixture))

        fixture.view.setWorkspaceActive(true)
        #expect(layer.needsDisplay())
        layer.displayIfNeeded()
        #expect(try drawnSize(of: fixture) == sizeInPixels(of: fixture))
    }

    @Test func aTabHiddenRightAfterItsSizeChangedHasNothingLeftToDraw() async throws {
        let fixture = try await shownFixture()
        defer { fixture.tearDown() }
        fixture.view.setFrameSize(Self.newSize)
        #expect(fixture.view.layer?.needsDisplay() == true)

        fixture.view.setWorkspaceActive(false)

        #expect(fixture.view.layer?.needsDisplay() == false)
        #expect(try drawnSize(of: fixture) == sizeInPixels(of: fixture))
    }

    @Test func aTabThatGetsItsSurfaceWhileHiddenDrawsNoNewSize() async throws {
        let fixture = try GhosttyTabFixture(makesItsSurfaceOnceTheProcessStarts: true)
        defer { fixture.tearDown() }
        fixture.view.setWorkspaceActive(false)
        try await fixture.start(printing: "printf STARTED")
        let layer = try #require(fixture.view.layer)
        layer.displayIfNeeded()

        fixture.view.setFrameSize(Self.newSize)

        #expect(!layer.needsDisplay())
    }

    @Test func aTabShownAgainAtTheSameSizeIsNotDrawnTwice() async throws {
        let fixture = try await shownFixture()
        defer { fixture.tearDown() }

        fixture.view.setWorkspaceActive(false)
        fixture.view.setWorkspaceActive(true)

        #expect(fixture.view.layer?.needsDisplay() == false)
    }

    private func shownFixture() async throws -> GhosttyTabFixture {
        let fixture = try GhosttyTabFixture()
        try await fixture.start(printing: "printf STARTED")
        try await expectEventually { fixture.screen.contains("STARTED") }
        fixture.view.layer?.displayIfNeeded()
        return fixture
    }

    private func sizeInPixels(of fixture: GhosttyTabFixture) throws -> NSSize {
        let layer = try #require(fixture.view.layer)
        return NSSize(width: layer.bounds.width * layer.contentsScale, height: layer.bounds.height * layer.contentsScale)
    }

    private func drawnSize(of fixture: GhosttyTabFixture) throws -> NSSize {
        let contents = try #require(fixture.view.layer?.contents)
        try #require(CFGetTypeID(contents as CFTypeRef) == IOSurfaceGetTypeID())
        let surface = unsafeDowncast(contents as AnyObject, to: IOSurface.self)
        return NSSize(width: surface.width, height: surface.height)
    }
}
