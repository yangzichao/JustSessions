import SwiftUI

extension ConversationSidebarView {
    @ViewBuilder
    var projectList: some View {
        let selectedConversations = selectedConversations
        let onboardingTourProjectID = onboardingTourProjectID
        let pinDragging = pinDragging
        let sections = hostSections
        let otherProjectsMove = { (projectID: String) in
            sections.lazy.compactMap { $0.otherProjectsMove(forProject: projectID) }.first
        }

        ScrollViewReader { scrollProxy in
            SidebarSelectionScrollView(
                isFocused: $isSidebarListFocused,
                onDismissSelection: dismissSidebarSelection
            ) {
                LazyVStack(alignment: .leading, spacing: SidebarIndentGuide.rowSpacing) {
                    if isSearching, searchScope.searchesMessagesAndBookmarks {
                        SidebarMessageSearchProgress(indexer: store.messageIndexer)
                    }
                    ForEach(sections) { section in
                        hostHeading(for: section)
                            .padding(.top, 14)
                            .padding(.bottom, 4)

                        if section.projects.isEmpty {
                            SidebarEmptyHostNote(
                                message: SidebarEmptyHostMessage(
                                    host: section.host,
                                    refreshStatus: store.hostRefreshStatuses[section.host],
                                    copyStep: store.remoteSessionCopySteps[section.host],
                                    isSearching: isSearching,
                                    recencyFilter: recencyFilter,
                                    statusFilter: statusFilter,
                                    isDisconnected: store.isDisconnected(section.host)
                                )
                            )
                            .onboardingTourStop(section.host == .thisMac ? .noSessionsYet : nil)
                        }

                        let rows = HostProjectRows(
                            parentLabels: ProjectParentLabels(projectsOnOneHost: section.projects),
                            visibleProjects: visibleProjects(in: section),
                            onboardingTourProjectID: onboardingTourProjectID,
                            pinDragging: pinDragging,
                            selectedConversations: selectedConversations,
                            otherProjectsMove: otherProjectsMove
                        )
                        ForEach(section.listRows(showingOtherProjects: showsOtherProjects(on: section.host))) { row in
                            switch row {
                            case .project(let project):
                                projectSection(for: project, among: rows)
                            case .otherProjects(let host, let projectCount):
                                SidebarOtherProjectsRow(
                                    projectCount: projectCount,
                                    isExpanded: showsOtherProjects(on: host),
                                    isDropTarget: pinDragging.isDroppingIntoOtherProjects(on: host),
                                    onToggle: { otherProjectsExpansion.toggle(on: host) }
                                )
                                .reportsSidebarRowFrame(row.id, to: pinDragging.rowFrames)
                            }
                        }
                        .padding(.horizontal, 8)
                    }
                }
                .sidebarRowFramesCoordinateSpace()
                .padding(.bottom, 12)
            }
            .onChange(of: OtherProjectsMembership(sections: sections)) { earlier, current in
                revealProjectMovedOutOfOtherProjects(from: earlier, to: current)
            }
            .task(id: projectToReveal) {
                guard let projectToReveal else { return }
                withAnimation { scrollProxy.scrollTo(SidebarRowID.project(path: projectToReveal), anchor: .center) }
                self.projectToReveal = nil
            }
            .modifier(
                SidebarListFollowingShownTab(store: store, listRow: listRow(ofShownTab:), listedRowID: listedRowID(of:))
            )
            .modifier(
                ProjectListFollowingShownSession(
                    shownSessionID: sessionSelection.onlySelectedConversationID,
                    listRow: listRow(ofShownSession:),
                    listedRowID: listedRowID(ofShownSession:)
                )
            )
        }
    }

    struct HostProjectRows {
        let parentLabels: ProjectParentLabels
        let visibleProjects: [ProjectConversationGroup]
        let onboardingTourProjectID: String?
        let pinDragging: SidebarPinDragging
        let selectedConversations: [Conversation]
        let otherProjectsMove: (String) -> OtherProjectsMove?
    }

    private func projectSection(for project: ProjectConversationGroup, among rows: HostProjectRows) -> some View {
        SidebarProjectSection(
            store: store,
            project: project,
            parentLabel: rows.parentLabels.label(for: project),
            pinDragging: rows.pinDragging,
            hostProjectRows: { rows.visibleProjects.map(SidebarPinDrag.Row.project) },
            isExpanded: isExpanded(project),
            sessionLimit: sessionLimit(for: project),
            isOnboardingTourProject: project.id == rows.onboardingTourProjectID,
            projectSelection: projectSelection,
            sessionSelection: sessionSelection,
            selectedConversations: rows.selectedConversations,
            showsSubagents: showsSubagents,
            subagentRows: subagentRows,
            onToggleSubagents: { subagentRows.toggle($0.id) },
            messageMatches: messageMatches,
            bookmarkMatches: bookmarkMatches,
            onToggleExpansion: { toggleExpansion(of: project.id) },
            onShowMoreSessions: { hiddenSessionCount in
                sessionRowLimits.showMore(inProject: project.id, hiddenSessionCount: hiddenSessionCount)
            },
            onClickProject: { handleProjectClick(project) },
            onNewSession: { provider in
                store.launchNewSessionFromProject(provider: provider, projectPath: project.projectPath)
            },
            onClickConversation: handleConversationClick,
            onSelectPendingNewSession: selectTab,
            onDroppedRowIntoTerminals: clearSelectionForDroppedRow,
            onRenameConversation: onRenameConversation,
            onRenameProject: { onRenameProject(project) },
            otherProjectsMove: rows.otherProjectsMove,
            onMoveProjects: moveProjects,
            onRemoveSelectedProjects: removeSelectedProjects,
            onRemoveSelectedProjectsAndDeleteSessions: requestRemovalOfSelectedProjectsAndTheirSessions,
            onRequestDeletion: onRequestDeletion
        )
    }
}
