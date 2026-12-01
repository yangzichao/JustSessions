enum FilesPanelTabDropTarget: Equatable {
    case insert(groupID: FilesPanelTabGroup.ID, indexAmongOthers: Int)
    case intoGroup(FilesPanelTabGroup.ID)
    case newGroup(after: FilesPanelTabGroup.ID)
}
