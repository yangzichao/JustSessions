import SwiftUI

extension ConversationSidebarView {
    @ViewBuilder
    var projectList: some View {
        let selectedConversations = selectedConversations
        let onboardingTourProjectID = onboardingTourProjectID
        let pinDragging = pinDragging

        ScrollViewReader { scrollProxy in
            SidebarSelectionScrollView(
                isFocused: $isSidebarListFocused,
                onDismissSelection: dismissSidebarSelection
            ) {
                LazyVStack(alignment: .leading, spacing: SidebarIndentGuide.rowSpacing) {
                    if isSearching, searchScope.searchesMessagesAndBookmarks {
                        SidebarMessageSearchProgress(indexer: store.messageIndexer)
                    }
                    ForEach(hostSections) { section in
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
                            section: section,
                            parentLabels: ProjectParentLabels(projectsOnOneHost: section.projects),
                            visibleProjects: visibleProjects(in: section),
                            onboardingTourProjectID: onboardingTourProjectID,
                            pinDragging: pinDragging,
                            selectedConversations: selectedConversations
                        )
                        ForEach(section.listedProjects) { project in
                            projectSection(for: project, among: rows)
                        }
                        .padding(.horizontal, 8)

                        if !section.otherProjects.isEmpty {
                            SidebarOtherProjectsRow(
                                projectCount: section.otherProjects.count,
                                isExpanded: showsOtherProjects(on: section.host),
                                onToggle: { otherProjectsExpansion.toggle(on: section.host) }
                            )
                            .padding(.horizontal, 8)
                            if showsOtherProjects(on: section.host) {
                                ForEach(section.otherProjects) { project in
                                    projectSection(for: project, among: rows)
                                }
                                .padding(.horizontal, 8)
                            }
                        }
                    }
                }
                .sidebarRowFramesCoordinateSpace()
                .padding(.bottom, 12)
            }
            .task(id: projectToReveal) {
                guard let projectToReveal else { return }
                withAnimation { scrollProxy.scrollTo(projectToReveal, anchor: .center) }
                self.projectToReveal = nil
            }
        }
    }

    struct HostProjectRows {
        let section: HostProjectSection
        let parentLabels: ProjectParentLabels
        let visibleProjects: [ProjectConversationGroup]
        let onboardingTourProjectID: String?
        let pinDragging: SidebarPinDragging
        let selectedConversations: [Conversation]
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
            onRemoveSelectedProjects: removeSelectedProjects,
            onRemoveSelectedProjectsAndDeleteSessions: requestRemovalOfSelectedProjectsAndTheirSessions,
            onRequestDeletion: onRequestDeletion
        )
    }
}
