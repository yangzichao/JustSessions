import Foundation

enum ProjectFilesPanelOwner: Hashable {
    case tab(UUID)
    case previewedSession(project: ProjectLocation)

    var tabID: UUID? {
        if case .tab(let id) = self { id } else { nil }
    }
}
