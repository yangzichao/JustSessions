import Testing

@testable import JustSessions

@MainActor
struct ColumnResizeDirectionTests {
    @Test func draggingRightWidensALeadingColumn() {
        #expect(ColumnResizeHandle.ResizedColumn.leading.widthChange(forDragBy: 20) == 20)
        #expect(ColumnResizeHandle.ResizedColumn.leading.widthChange(forDragBy: -20) == -20)
    }

    @Test func draggingLeftWidensATrailingColumn() {
        #expect(ColumnResizeHandle.ResizedColumn.trailing.widthChange(forDragBy: -20) == 20)
        #expect(ColumnResizeHandle.ResizedColumn.trailing.widthChange(forDragBy: 20) == -20)
    }
}
