import Foundation

struct FilesPanelPreviewRequest: Equatable {
    let id = UUID()
    let file: ProjectFileReference
    let project: ProjectLocation
    let filesPanelID: UUID
}
