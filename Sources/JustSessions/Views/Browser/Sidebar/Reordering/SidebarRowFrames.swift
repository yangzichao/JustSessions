import SwiftUI

@MainActor
final class SidebarRowFrames {
    nonisolated static let coordinateSpace = "sidebarProjectList"

    private struct ReportedFrame {
        let projectPath: String?
        let frame: CGRect
    }

    private var reportedFrames: [SidebarRowID: ReportedFrame] = [:]

    func report(_ frame: CGRect?, ofRow rowID: SidebarRowID, inProject projectPath: String?) {
        reportedFrames[rowID] = frame.map { ReportedFrame(projectPath: projectPath, frame: $0) }
    }

    var framesByRowID: [SidebarRowID: CGRect] {
        reportedFrames.mapValues(\.frame)
    }

    func frame(ofRow rowID: SidebarRowID) -> CGRect? {
        reportedFrames[rowID]?.frame
    }

    func bottom(ofProject projectPath: String) -> CGFloat? {
        reportedFrames.values.filter { $0.projectPath == projectPath }.map(\.frame.maxY).max()
    }
}

private struct SidebarRowFrameReporting: ViewModifier {
    let rowID: SidebarRowID
    let projectPath: String?
    let rowFrames: SidebarRowFrames

    @State private var lastFrame = LastFrame()

    private final class LastFrame {
        var frame: CGRect?
    }

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named(SidebarRowFrames.coordinateSpace))
            } action: { frame in
                lastFrame.frame = frame
                rowFrames.report(frame, ofRow: rowID, inProject: projectPath)
            }
            // A lazy stack row that comes back where it was appears again with no geometry change.
            .onAppear { rowFrames.report(lastFrame.frame, ofRow: rowID, inProject: projectPath) }
            .onDisappear { rowFrames.report(nil, ofRow: rowID, inProject: projectPath) }
    }
}

extension View {
    func reportsSidebarRowFrame(_ rowID: SidebarRowID, inProject projectPath: String? = nil, to rowFrames: SidebarRowFrames)
        -> some View
    {
        modifier(SidebarRowFrameReporting(rowID: rowID, projectPath: projectPath, rowFrames: rowFrames))
    }

    func sidebarRowFramesCoordinateSpace() -> some View {
        coordinateSpace(.named(SidebarRowFrames.coordinateSpace))
    }
}
