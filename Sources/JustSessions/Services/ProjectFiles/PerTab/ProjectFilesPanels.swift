import Foundation
import Observation

@MainActor
@Observable
final class ProjectFilesPanels {
    private(set) var shown: ProjectFilesPanelModel

    @ObservationIgnored private var owner: ProjectFilesPanelOwner?
    @ObservationIgnored private var panelsByOwner: [ProjectFilesPanelOwner: ProjectFilesPanelModel] = [:]
    @ObservationIgnored private var isShown = false

    init(firstPanel: ProjectFilesPanelModel = ProjectFilesPanelModel()) {
        shown = firstPanel
    }

    func follow(_ project: ProjectLocation, for newOwner: ProjectFilesPanelOwner, hostIsDisconnected: Bool) {
        guard newOwner != owner || project != shown.project else { return }
        let previousOwner = owner
        let returningPanel = panelReturning(to: newOwner, project: project)
        owner = newOwner

        if let returningPanel, !returningPanel.looksLike(shown) {
            let leavingPanel = shown
            shown = returningPanel
            leavingPanel.pause()
            keep(leavingPanel, for: previousOwner)
            returningPanel.resume(isShown: isShown, hostIsDisconnected: hostIsDisconnected)
        } else if project == shown.project {
            keep(returningPanel ?? shown.makePausedCopy(), for: previousOwner)
        } else if shown.project == nil {
            shown.follow(project, hostIsDisconnected: hostIsDisconnected)
        } else {
            let leavingPanel = shown
            let newPanel = leavingPanel.makePausedCopy()
            newPanel.follow(project, hostIsDisconnected: hostIsDisconnected)
            shown = newPanel
            leavingPanel.pause()
            keep(leavingPanel, for: previousOwner)
            newPanel.setShown(isShown)
        }
    }

    func show(_ request: FilesPanelPreviewRequest, hostIsDisconnected: Bool) {
        follow(request.project, for: .tab(request.filesPanelID), hostIsDisconnected: hostIsDisconnected)
        shown.openFile(request.file)
    }

    func setShown(_ isShown: Bool) {
        self.isShown = isShown
        shown.setShown(isShown)
    }

    func closePanels(ofTabsOtherThan openTabPanelIDs: Set<UUID>) {
        func belongsToAClosedTab(_ owner: ProjectFilesPanelOwner) -> Bool {
            owner.tabID.map { !openTabPanelIDs.contains($0) } ?? false
        }
        for (owner, panel) in panelsByOwner where belongsToAClosedTab(owner) {
            panel.close()
            panelsByOwner[owner] = nil
        }
        if let owner, belongsToAClosedTab(owner) { self.owner = nil }
    }

    private func panelReturning(to newOwner: ProjectFilesPanelOwner, project: ProjectLocation) -> ProjectFilesPanelModel? {
        guard let panel = panelsByOwner.removeValue(forKey: newOwner) else { return nil }
        if case .previewedSession = newOwner, project == shown.project {
            panel.close()
            return nil
        }
        return panel
    }

    private func keep(_ panel: ProjectFilesPanelModel, for owner: ProjectFilesPanelOwner?) {
        guard let owner, owner != self.owner, owner.tabID != nil || panel.tabGroups.hasOpenFiles else {
            panel.close()
            return
        }
        panelsByOwner[owner] = panel
    }
}
