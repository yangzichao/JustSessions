import SwiftUI

extension RandomTip {
    var message: LocalizedStringKey {
        switch self {
        case .resumeSession:
            "Continue any past session in its own CLI and folder: just double-click it."
        case .newSessionAnyCLI:
            "Start a session in any installed CLI, or a plain terminal, with ⌘N."
        case .readWithoutRunning:
            "Click a session to read it without starting its CLI."
        case .keepRunning:
            "Quit the app and your CLIs keep running: close tabs with **Keep running**."
        case .reopenTabs:
            "Quit or restart your Mac: your tabs reopen, and CLIs still in tmux reattach."
        case .unseenTurn:
            "A blue dot means a CLI finished a turn you haven't seen yet."
        case .sshHosts:
            "Browse and resume sessions on other machines with **Add SSH host…**."
        case .checkSSHHost:
            "Sessions failing on an SSH host? Right-click it and choose **Check this host…** to see why and fix it with an agent."
        case .splitView:
            "Put two tabs side by side: right-click a tab for split view."
        case .dragIntoSplitView:
            "Drag a session or tab onto the terminal: to an edge for split view, to the middle to show it alone."
        case .selectSeveralSessions:
            "⌘-click to select several sessions, then resume or delete them together."
        case .branch:
            "Try another direction without touching the original: **Branch** a session."
        case .waitingForYouFilter:
            "See which sessions are waiting on you: filter by **Waiting for you**."
        case .notifications:
            "Get notified when a CLI finishes a turn or needs you. Choose which in Settings → Notifications."
        case .readingWindow:
            "Read a conversation in its own window with **Open in new window**."
        case .pin:
            "Pin your most-used sessions and projects to the top from their right-click menu."
        case .openProjectInEditor:
            "Open a project in your editor straight from its right-click menu."
        case .archiveProject:
            "Archive projects you're done with; restore them anytime from the host's **+** menu."
        case .showSubagents:
            "See the sessions a session's subagents ran: turn them on in Settings → Sidebar."
        case .dragTabToNewWindow:
            "Drag a tab out of the tab bar to give it its own window."
        case .collapseTabGroup:
            "Click a project's label in the tab bar to fold away its tabs."
        case .backAndForward:
            "Jump back to the tab or session you just left with ⌘[, forward with ⌘]."
        case .tabByPosition:
            "Switch tabs with ⌘1 to ⌘9, even while typing in a CLI."
        case .hideSidebar:
            "Give the terminal the whole window: ⌘B hides the sidebar."
        case .textSize:
            "Make text bigger or smaller with ⌘+ and ⌘−, in terminals and conversations."
        case .dropFiles:
            "Drop files from Finder onto a terminal on this Mac to paste their paths."
        case .ghosttyEngine:
            "Prefer Ghostty's renderer? Pick it in Settings → Terminal → Engine. New tabs use it."
        case .computerUse:
            "Want computer use? Add a computer-use MCP server to your CLI, then allow Accessibility in Settings → Permissions."
        case .filesPanel:
            "See a project's files and Git changes beside the terminal: ⌥⌘B shows the Files panel."
        case .previewFileFromTerminal:
            "⌘-click a file path in a terminal to preview it in the Files panel."
        case .filesPanelAtBottom:
            "Want the Files panel below the terminal? Choose **View → Move Files to Bottom**, or drag its header there."
        case .reopenClosedTab:
            "Closed a tab by mistake? ⇧⌘T brings it back."
        case .splitRightOrDown:
            "Right-click the current tab and choose **Split right** or **Split down** to open a session or terminal beside it."
        case .bookmarks:
            "Bookmark a message with ⌘D in the reader or a CLI tab; ⇧⌘D gives it a label and tags."
        case .conversationMap:
            "See each CLI tab's conversation beside it, and click a message to read it: **View → Show Conversation Map**."
        case .deleteWhenTabCloses:
            "Just trying something? In New session (⌘N), tick **Delete the session when its tab closes**."
        case .searchNamesOnly:
            "Too many search results? Choose **Names only** under the search field to match project and session names."
        case .hideCLISessions:
            "Don't use one of the CLIs? Turn it off under **Show sessions from** in Settings → Sidebar to hide its sessions."
        case .forwardPort:
            "Open a host's dev server in your browser: **Forward a port…** in the host's ⋯ menu brings it to localhost."
        case .pasteImage:
            "Copied a screenshot? ⌘V attaches it in Claude Code, on SSH hosts too."
        case .selectPrompt:
            "In most CLI tabs, ⌘A selects just the prompt you're typing, to copy or replace it."
        case .optionAsMeta:
            "Can't type brackets or other Option characters in a terminal? Turn off **Use Option as Meta** in Settings → Terminal."
        case .copyOnSelect:
            "Don't want selected terminal text copied right away? Turn off **Copy on select** in Settings → Terminal, then use ⌘C."
        case .interfaceSize:
            "Make the sidebar, tabs, and sheets bigger or smaller with **Interface size** in Settings → Appearance."
        case .statistics:
            "See the tokens and estimated cost of all your sessions, by day, project, or model: **JustSessions → Statistics…**."
        case .goToByName:
            "Press ⌘K and type part of a name to go to a tab, session, or project."
        case .agentsFindSessions:
            "An agent can search and read your past sessions, from any CLI. Tell it to run **\"$JUSTSESSIONS_CLI\" --help**."
        case .keepOnTop:
            "Keep a window above your other apps, even one with a single tab you dragged out: **Window → Keep on Top**."
        }
    }
}
