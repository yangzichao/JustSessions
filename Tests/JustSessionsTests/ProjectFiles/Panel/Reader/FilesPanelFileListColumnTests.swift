import Testing

@testable import JustSessions

@MainActor
struct FilesPanelFileListColumnTests {
    @Test func theFileListShowsBesideTheFileOnlyWhenTheFileKeeps320Points() {
        #expect(!FilesPanelFileListColumn.fits(inReaderWidth: 360))
        #expect(!FilesPanelFileListColumn.fits(inReaderWidth: 480))
        #expect(FilesPanelFileListColumn.fits(inReaderWidth: 481))
    }

    @Test func theFileListKeepsItsWidthBetween160PointsAndWhatLeavesTheFile320() {
        #expect(FilesPanelFileListColumn.width(saved: 220, inReaderWidth: 700) == 220)
        #expect(FilesPanelFileListColumn.width(saved: 100, inReaderWidth: 700) == 160)
        #expect(FilesPanelFileListColumn.width(saved: 600, inReaderWidth: 700) == 379)
    }
}
