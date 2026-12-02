import Testing

@testable import JustSessions

struct FilesPanelTabArrangementTests {
    @Test func anArrangementKeepsItsGroupsThroughItsStoredValue() {
        let arrangement = FilesPanelTabArrangement(groups: [
            .init(tabs: [.changes], selectedTab: nil), .init(tabs: [.files], selectedTab: .files),
        ])

        #expect(FilesPanelTabArrangement(rawValue: arrangement.rawValue) == arrangement)
    }

    @Test func theStoredValueIsTheSameTextEveryTime() {
        #expect(FilesPanelTabArrangement.standard.rawValue == #"{"groups":[{"selectedTab":"files","tabs":["files","changes"]}]}"#)
        #expect(
            FilesPanelTabArrangement(rawValue: #"{"groups":[{"tabs":["files","changes"],"selectedTab":"files"}]}"#) == .standard)
    }

    @Test(arguments: [
        "", "not json", #"{"groups":[]}"#, #"{"groups":[{"tabs":["files"]}]}"#,
        #"{"groups":[{"tabs":["files","files","changes"]}]}"#,
        #"{"groups":[{"tabs":["files"]},{"tabs":["changes"]},{"tabs":[]}]}"#,
        #"{"groups":[{"tabs":["files","changes"],"selectedTab":"terminal"}]}"#,
        #"{"groups":[{"tabs":["files"],"selectedTab":"changes"},{"tabs":["changes"]}]}"#,
    ])
    func aStoredValueThatDoesNotPlaceFilesAndChangesOnceEachIsIgnored(_ storedValue: String) {
        #expect(FilesPanelTabArrangement(rawValue: storedValue) == nil)
    }
}
