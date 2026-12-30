import SwiftUI

struct ConversationBrowserView: View {
    let store: ConversationStore
    @Binding var searchText: String
    @Binding var recencyFilter: SessionRecencyFilter
    @Binding var providerFilter: ConversationProviderFilter
    @Binding var statusFilter: SessionStatusFilter
    @Binding var archiveFilter: SessionArchiveFilter
    let onRename: (Conversation) -> Void
    let onRenameProject: (ProjectConversationGroup) -> Void
    let onRequestDeletion: (SessionDeletionRequest) -> Void

    @State var sessionSelection = SessionMultiSelection()
    @State var navigationHistory = WorkspaceNavigationHistory()
    @State private var messageSearch = SidebarMessageSearch()
    @State private var transcriptMatchReveal: TranscriptMatchReveal?
    @State private var newSessionSheetRequest: NewSessionSheetRequest?
    @State private var appWideSheet: AppWideSheet?
    @State private var closingTerminalID: UUID?
    @State private var closingSeveralTabs: SeveralTabsClosingRequest?
    @State private var projectFilesPanels = ProjectFilesPanels()
    @State private var isFilesPanelExpanded = false
    @SceneStorage("isSidebarHidden") private var isSidebarHidden = false
    @SceneStorage("isFilesPanelShown") private var isFilesPanelShown = false
    @AppStorage(FilesPanelPosition.userDefaultsKey) private var filesPanelPosition = FilesPanelPosition.right
    @SceneStorage("filesPanelSearch") private var filesPanelSearchText = ""
    @AppStorage(SidebarSearchScope.userDefaultsKey) private var searchScope: SidebarSearchScope = .everything
    @StateObject private var updateManager = SparkleUpdateManager()
    @StateObject private var onboardingTour = OnboardingTour()

    private var bookmarkMatches: [String: [MessageBookmark]] {
        guard !searchText.isEmpty, searchScope.searchesMessagesAndBookmarks, let query = MessageBookmarkQuery(searchText)
        else { return [:] }
        return store.messageBookmarks.matches(for: query, includingSnippets: false)
    }

    private var messageMatches: [String: SessionMessageMatch] {
        guard !searchText.isEmpty, searchScope.searchesMessagesAndBookmarks else { return [:] }
        return messageSearch.results.matchesByConversationID
    }

    private func makeFilteredProjection(
        bookmarkMatches: [String: [MessageBookmark]],
        messageMatches: [String: SessionMessageMatch]
    ) -> FilteredSidebarProjection {
        store.filteredSidebarProjection(
            providerFilter: providerFilter,
            recencyFilter: recencyFilter,
            statusFilter: statusFilter,
            archiveFilter: archiveFilter,
            searchText: searchText,
            messageMatchConversationIDs: Set(messageMatches.keys).union(bookmarkMatches.keys)
        )
    }

    private func selectConversation(
        _ conversation: Conversation,
        bookmarkMatches: [String: [MessageBookmark]],
        messageMatches: [String: SessionMessageMatch]
    ) {
        if !searchText.isEmpty, let bookmark = bookmarkMatches[conversation.id]?.first {
            sessionSelection.selectOnly(conversation.id)
            store.selectTerminal(nil)
            transcriptMatchReveal = TranscriptMatchReveal(conversationID: conversation.id, entryID: bookmark.entryID, query: "")
        } else if let match = messageMatches[conversation.id] {
            sessionSelection.selectOnly(conversation.id)
            store.selectTerminal(nil)
            transcriptMatchReveal = TranscriptMatchReveal(
                conversationID: conversation.id, entryID: match.entryID, query: messageSearch.results.query
            )
        } else if store.showRunningCLI(for: conversation) {
            sessionSelection.clear()
        } else {
            sessionSelection.selectOnly(conversation.id)
            store.selectTerminal(nil)
        }
    }

    private var startableProjects: [ProjectConversationGroup] {
        store.sidebarProjectGroups.filter(\.canStartNewSession)
    }

    private var focusedConversation: Conversation? {
        guard let conversationID = sessionSelection.onlySelectedConversationID else { return nil }
        return store.conversation(withID: conversationID)
    }

    var body: some View {
        let bookmarkMatches = bookmarkMatches
        let messageMatches = messageMatches
        let filteredProjection = makeFilteredProjection(bookmarkMatches: bookmarkMatches, messageMatches: messageMatches)

        ResizableSidebarLayout(
            isSidebarHidden: isSidebarHidden,
            detailNeedsAtLeast: isFilesPanelShown && filesPanelPosition == .right
                ? FilesPanelWidthLimits.narrowestAreaWithPanelAtRight : 0
        ) {
            ConversationSidebarView(
                store: store,
                searchText: $searchText,
                searchScope: $searchScope,
                recencyFilter: $recencyFilter,
                providerFilter: $providerFilter,
                statusFilter: $statusFilter,
                archiveFilter: $archiveFilter,
                sessionSelection: $sessionSelection,
                projects: filteredProjection.projects,
                allSessionCount: filteredProjection.allSessionCount,
                recentSessionCount: filteredProjection.recentSessionCount,
                runningSessionCount: filteredProjection.runningSessionCount,
                waitingSessionCount: filteredProjection.waitingSessionCount,
                archivedSessionCount: filteredProjection.archivedSessionCount,
                messageMatches: messageMatches,
                bookmarkMatches: bookmarkMatches,
                onNewSession: { newSessionSheetRequest = NewSessionSheetRequest(host: defaultNewSessionHost) },
                onSelectConversation: {
                    selectConversation($0, bookmarkMatches: bookmarkMatches, messageMatches: messageMatches)
                },
                onRenameConversation: onRename,
                onRenameProject: onRenameProject,
                onRequestDeletion: onRequestDeletion,
                onCloseTerminal: { requestClosingTerminal($0) },
                onCloseTabGroup: { requestClosingTabs($0, subject: .group(projectName: $1)) },
                onCloseSelectedTabs: { requestClosingTabs($0, subject: .selectedTabs) }
            )
        } detail: {
            WorkspaceTabBarLayout(
                store: store,
                isSidebarHidden: isSidebarHidden,
                onRenameConversation: onRename,
                onNewSession: { newSessionSheetRequest = NewSessionSheetRequest(host: defaultNewSessionHost) },
                onCloseTerminal: { requestClosingTerminal($0) },
                onDeleteConversation: { onRequestDeletion(.conversation($0)) },
                onCloseTabGroup: { requestClosingTabs($0, subject: .group(projectName: $1)) }
            ) {
                ResizableFilesPanelLayout(isPanelShown: isFilesPanelShown, isPanelExpanded: isFilesPanelExpanded) {
                    WorkspaceDetailView(
                        store: store,
                        sessionSelection: sessionSelection,
                        transcriptMatchReveal: transcriptMatchReveal,
                        onRename: onRename,
                        onNewSessionInSplitChooser: { chooserID in
                            store.awaitNewTab(inSplitChooser: chooserID)
                            newSessionSheetRequest = NewSessionSheetRequest(host: defaultNewSessionHost)
                        },
                        onCloseTerminal: { requestClosingTerminal($0) },
                        onDelete: { onRequestDeletion(.conversation($0)) }
                    )
                } panel: {
                    FilesPanelOfShownTab(
                        store: store, panels: projectFilesPanels, searchText: $filesPanelSearchText, isExpanded: $isFilesPanelExpanded)
                }
            }
        }
        .background(
            SidebarMessageSearchDriver(
                indexer: store.messageIndexer,
                search: messageSearch,
                typedQuery: searchScope.messageSearchQuery(typedQuery: searchText),
                conversations: store.sidebarConversations,
                conversationsRevision: store.conversationsRevision,
                hiddenProviders: store.hiddenConversationProviders
            )
        )
        .onChange(of: isFilesPanelShown) { _, isShown in
            if !isShown { isFilesPanelExpanded = false }
        }
        .modifier(FilesPanelTabArrangementRestoring(panels: projectFilesPanels))
        .onChange(of: sessionSelection.onlySelectedConversationID) { _, conversationID in
            if conversationID != transcriptMatchReveal?.conversationID { transcriptMatchReveal = nil }
        }
        .onChange(of: store.hiddenConversationProviders) { _, hiddenProviders in
            if let provider = providerFilter.provider, hiddenProviders.hides(provider) { providerFilter = .all }
        }
        .modifier(
            WorkspaceNavigationControls(
                store: store,
                history: $navigationHistory,
                sessionSelection: $sessionSelection,
                isSidebarHidden: $isSidebarHidden,
                isFilesPanelShown: $isFilesPanelShown,
                listedConversationIDs: filteredProjection.listedConversationIDs,
                isEnabled: workspaceTabCommandsEnabled,
                onNewSession: { newSessionSheetRequest = NewSessionSheetRequest(host: $0.host, projectPath: $0.path) }
            )
        )
        .helpTagLayer()
        .focusedSceneValue(\.isSidebarHidden, $isSidebarHidden)
        .focusedSceneValue(\.isFilesPanelShown, $isFilesPanelShown)
        .background(SelectedTabTextZoomTarget(store: store))
        .sheet(item: $newSessionSheetRequest) { sheetRequest in
            let startableProjects = startableProjects
            NewSessionSheet(
                initialKind: newSessionKind,
                initialHost: sheetRequest.host,
                initialProjectPath: sheetRequest.projectPath
                    ?? newSessionProjectPath(on: sheetRequest.host, startableProjects: startableProjects),
                hosts: store.hosts,
                providersByHost: store.newSessionProvidersByHost,
                recentProjects: startableProjects,
                startCommands: store.cliStartCommands,
                onSaveStartCommand: { try await store.saveStartCommand($0, for: $1, on: $2) }
            ) { request in
                switch request.launch {
                case .cli(let provider, let deletesSessionWhenClosed):
                    try await store.launchNewSession(
                        provider: provider,
                        host: request.host,
                        folder: request.folder,
                        creatingMissingFolder: request.creatingMissingFolder,
                        deletesSessionWhenClosed: deletesSessionWhenClosed
                    )
                case .plainTerminal:
                    try await store.openPlainTerminal(
                        host: request.host,
                        folder: request.folder,
                        creatingMissingFolder: request.creatingMissingFolder
                    )
                }
            }
            .appLanguage(from: .shared)
        }
        .dismissesOnClickOutside(item: $newSessionSheetRequest)
        .onChange(of: newSessionSheetRequest == nil) { _, isClosed in
            if isClosed { store.stopAwaitingNewTabInSplitChooser() }
        }
        .sheet(item: hostCheckBinding) { state in
            HostCheckSheet(store: store, presentedState: state)
                .appLanguage(from: .shared)
        }
        .dismissesOnClickOutside(item: hostCheckBinding)
        .showsAppWideSheets($appWideSheet, store: store, onCheckForUpdates: { updateManager.checkForUpdates() })
        .modifier(
            WorkspaceTabActionsValue(
                store: store,
                isEnabled: workspaceTabCommandsEnabled,
                newSession: { newSessionSheetRequest = NewSessionSheetRequest(host: defaultNewSessionHost) },
                requestClosingTab: { requestClosingTerminal($0) }
            )
        )
        .modifier(
            TerminalTabCloseConfirmation(
                store: store,
                closingSessionID: $closingTerminalID,
                tabCloseChoiceSettingsStore: .shared,
                plainTerminalCloseChoiceSettingsStore: .shared
            )
        )
        .modifier(SeveralTabsCloseConfirmation(store: store, request: $closingSeveralTabs))
        .modifier(
            ProjectFilesFollowing(
                store: store, panels: projectFilesPanels, isPanelShown: isFilesPanelShown, previewedConversation: focusedConversation)
        )
        .modifier(
            FilesPanelPreviewRequests(store: store, panels: projectFilesPanels, isPanelShown: $isFilesPanelShown)
        )
        .modifier(SSHProjectRereading(store: store, panels: projectFilesPanels))
        .modifier(AllBookmarksPresenter(store: store))
        .modifier(
            OnboardingTipsPresenter(
                store: store,
                tour: onboardingTour,
                tipsStore: .shared,
                listsProjectWithSessions: filteredProjection.projects.contains { !$0.conversations.isEmpty },
                focusedConversation: focusedConversation,
                isSidebarShown: !isSidebarHidden,
                filesPanels: projectFilesPanels,
                isFilesPanelShown: isFilesPanelShown,
                isReadyForTips: workspaceTabCommandsEnabled,
                onStartTour: { isSidebarHidden = false }
            ))
    }

    private func requestClosingTerminal(_ id: UUID?) {
        guard let id, let closingTab = store.terminalSessions.first(where: { $0.id == id }) else { return }
        guard !store.deletesSessionWhenClosed(closingTab) else {
            store.closeTabDeletingItsSession(id)
            return
        }
        switch closingTab.closingNeed {
        case .nothingStarted:
            store.closeTerminal(id)
        case .alreadyEnded:
            store.closeTerminal(id, endingTmuxSession: true)
        case .canKeepCLIRunning:
            let savedChoice = TabCloseChoiceSettingsStore.shared.choice(for: closingTab.host)
            if let endsTmuxSession = savedChoice.endsTmuxSessionWithoutAsking {
                store.closeTerminal(id, endingTmuxSession: endsTmuxSession)
            } else {
                closingTerminalID = id
            }
        case .plainTerminal where PlainTerminalCloseChoiceSettingsStore.shared.choice == .closeWithoutAsking:
            store.closeTerminal(id)
        case .plainTerminal, .cliStopsWithTab:
            closingTerminalID = id
        }
    }

    private func requestClosingTabs(_ tabIDs: [UUID], subject: SeveralTabsClosingRequest.Subject) {
        guard tabIDs.count > 1 else {
            requestClosingTerminal(tabIDs.first)
            return
        }
        let question = store.closingQuestion(
            forTabs: tabIDs,
            tabCloseChoices: TabCloseChoiceSettingsStore.shared.choices,
            plainTerminalCloseChoice: PlainTerminalCloseChoiceSettingsStore.shared.choice
        )
        if question == .closeWithoutAsking {
            store.closeTabs(tabIDs, as: TabCloseChoiceSettingsStore.shared.choices)
        } else {
            closingSeveralTabs = SeveralTabsClosingRequest(subject: subject, tabIDs: tabIDs, question: question)
        }
    }

    var workspaceTabCommandsEnabled: Bool {
        newSessionSheetRequest == nil && appWideSheet == nil && closingTerminalID == nil && closingSeveralTabs == nil
            && store.hostCheck == nil && store.hostDisconnectQuestion == nil && !store.showsAllBookmarks
    }

    private var hostCheckBinding: Binding<HostCheckSheetState?> {
        Binding(get: { store.hostCheck }, set: { store.hostCheck = $0 })
    }

    private var newSessionKind: NewSessionKind {
        if let selectedTerminal = store.selectedTerminal {
            return selectedTerminal.provider.map(NewSessionKind.cli) ?? .plainTerminal
        }
        return .cli(providerFilter.provider ?? .codex)
    }

    private var defaultNewSessionHost: SessionHost {
        let host = store.selectedTerminal?.host ?? focusedConversation?.host ?? .thisMac
        return store.hosts.contains(host) ? host : .thisMac
    }

    private func newSessionProjectPath(on host: SessionHost, startableProjects: [ProjectConversationGroup]) -> String {
        if let selectedTerminal = store.selectedTerminal, selectedTerminal.host == host {
            return selectedTerminal.projectPath
        }
        if let focusedConversation, focusedConversation.host == host { return focusedConversation.projectPath }
        return startableProjects.first { $0.host == host }?.location.path ?? ""
    }
}

private struct SelectedTabTextZoomTarget: View {
    let store: ConversationStore

    var body: some View {
        TextZoomTargetReporter(target: store.selectedTerminalID == nil ? .conversation : .terminals)
    }
}

private struct WorkspaceTabActionsValue: ViewModifier {
    let store: ConversationStore
    let isEnabled: Bool
    let newSession: () -> Void
    let requestClosingTab: (UUID?) -> Void

    func body(content: Content) -> some View {
        content
            .focusedSceneValue(
                \.workspaceTabActions,
                WorkspaceTabActions(
                    tabCount: store.terminalSessions.count,
                    hasSelectedTab: store.selectedTerminal != nil,
                    isSplitShown: store.isSplitViewShown,
                    shownSplitOrientation: store.shownSplitOrientation ?? .sideBySide,
                    canOpenSplitChooser: store.canOpenSplitChooser,
                    canReopenClosedTab: store.canReopenClosedTab,
                    isEnabled: isEnabled,
                    newSession: newSession,
                    reopenClosedTab: { store.reopenClosedTab() },
                    closeSelectedTab: {
                        if store.selectsShownSplitChooser, let chooser = store.shownSplitChooser {
                            store.closeSplitChooser(chooser.id)
                        } else {
                            requestClosingTab(store.selectedTerminalID)
                        }
                    },
                    selectAdjacentTab: { store.selectAdjacentTerminal(movingForward: $0) },
                    selectTab: { store.selectTerminal(shortcutNumber: $0) },
                    openSplitChooser: { store.openSplitChooser() },
                    separateShownSplit: { performOnShownSplitView(.separateViews) },
                    closeShownSplitView: { performOnShownSplitView(.closeView($0)) },
                    reverseShownSplit: { performOnShownSplitView(.reverseViews) },
                    toggleShownSplitOrientation: {
                        performOnShownSplitView(.setOrientation((store.shownSplitOrientation ?? .sideBySide).toggled))
                    }
                )
            )
            .background(
                WorkspaceTabCycleShortcuts(
                    isEnabled: isEnabled && !store.terminalSessions.isEmpty,
                    onSelectAdjacentTab: { store.selectAdjacentTerminal(movingForward: $0) }
                ))
    }

    private func performOnShownSplitView(_ action: TerminalTabSplitAction) {
        guard store.isSplitViewShown, let selectedTerminalID = store.selectedTerminalID else { return }
        store.performSplitAction(action, fromTab: selectedTerminalID) { requestClosingTab($0) }
    }
}
