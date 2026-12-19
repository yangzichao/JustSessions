import Combine
import Foundation

extension ConversationStore {
    var keepsTmuxSelection: Bool { !terminalCopyOnSelectStore.copiesOnSelect }

    func followCopyOnSelect() -> AnyCancellable {
        terminalCopyOnSelectStore.$copiesOnSelect.dropFirst().sink { [weak self] copiesOnSelect in
            // `@Published` sends the new value before the property has it, which the remade tabs' commands read.
            Task { @MainActor in self?.setTmuxKeepsSelection(!copiesOnSelect) }
        }
    }

    func setTmuxKeepsSelection(_ keepsSelection: Bool, remoteRunner: RemoteHostCommandRunner = RemoteHostCommandRunner()) {
        let tabsInTmux = terminalSessions.filter { $0.tmuxSessionName != nil }
        for host in Set(tabsInTmux.map(\.host)) { remakeTabsWaitingToBeShown(on: host) }
        for host in Set(tabsInTmux.filter(\.isRunning).map(\.host)) {
            switch host {
            case .thisMac:
                guard let tmuxServer = commandResolver.thisMacTmuxServer() else { continue }
                tmuxCommandQueues.runAfterEarlierCommands(on: host) { tmuxServer.setKeepsSelection(keepsSelection) }
            case .ssh(let destination):
                let command = RemoteTmuxCommands.setKeepsSelectionCommand(keepsSelection, on: destination)
                tmuxCommandQueues.runAfterEarlierCommands(on: host) { _ = remoteRunner.run(destination, command, 30) }
            }
        }
    }

    func returnToTheBottomOnceKeptSelectionIsCopied(
        in tab: TerminalSession, remoteRunner: RemoteHostCommandRunner = RemoteHostCommandRunner()
    ) {
        tab.terminalView.selectionClipboard.onCopyOfWaitingText = { [weak self, weak tab] in
            guard let self, let tab, tab.isRunning, let tmuxSessionName = tab.tmuxSessionName else { return }
            switch tab.host {
            case .thisMac:
                guard let tmuxServer = commandResolver.thisMacTmuxServer() else { return }
                tmuxCommandQueues.runAfterEarlierCommands(on: .thisMac) {
                    _ = tmuxServer.run(TmuxKeptSelection.returnToTheBottomArguments(sessionName: tmuxSessionName))
                }
            case .ssh(let destination):
                let command = RemoteTmuxCommands.returnToTheBottomCommand(tmuxSessionName, on: destination)
                tmuxCommandQueues.runAfterEarlierCommands(on: tab.host) { _ = remoteRunner.run(destination, command, 30) }
            }
        }
    }
}
