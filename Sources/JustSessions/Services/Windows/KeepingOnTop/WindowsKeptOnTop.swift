import AppKit
import Combine

@MainActor
final class WindowsKeptOnTop: ObservableObject {
    static let shared = WindowsKeptOnTop()
    private static let savedChoiceKey = "keepsWindowOnTop"

    enum Kind {
        case workspace
        case reading
    }

    private struct OpenWindow {
        weak var window: NSWindow?
        let kind: Kind
        var isKeptOnTop = false
    }

    @Published private(set) var isFrontWindowKeptOnTop: Bool?

    private var openWindowsOldestFirst: [OpenWindow] = []
    private weak var frontWindow: NSWindow?
    private let userDefaults: UserDefaults
    private var observations: Set<AnyCancellable> = []

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        observe(NSWindow.didBecomeMainNotification) { [weak self] in self?.windowCameToFront($0) }
        observe(NSWindow.didBecomeKeyNotification) { [weak self] in self?.showAboveWindowsKeptOnTop($0) }
        observe(NSWindow.willCloseNotification) { [weak self] in self?.windowWillClose($0) }
        observe(NSWindow.didEnterFullScreenNotification) { [weak self] in self?.lowerInFullScreen($0) }
        observe(NSWindow.didExitFullScreenNotification) { [weak self] in self?.raiseAfterFullScreen($0) }
    }

    func isKeptOnTop(_ window: NSWindow) -> Bool {
        openWindowsOldestFirst.first { $0.window === window }?.isKeptOnTop == true
    }

    func windowOpened(_ window: NSWindow, as kind: Kind) {
        guard !isOpen(window) else { return }
        let isKeptOnTop =
            isFrontWindowKeptOnTop ?? (openWindowsOldestFirst.isEmpty && userDefaults.bool(forKey: Self.savedChoiceKey))
        openWindowsOldestFirst.append(OpenWindow(window: window, kind: kind))
        if isKeptOnTop { setKeptOnTop(true, window) }
        if window.isMainWindow { windowCameToFront(window) }
    }

    func broughtForwardFromFrontWindow(_ window: NSWindow) {
        if isFrontWindowKeptOnTop == true { setKeptOnTop(true, window) }
    }

    func setFrontWindowKeptOnTop(_ isKeptOnTop: Bool) {
        guard let frontWindow else { return }
        setKeptOnTop(isKeptOnTop, frontWindow)
        publishFrontWindow()
        saveChoiceForNextLaunch()
    }

    private func setKeptOnTop(_ isKeptOnTop: Bool, _ window: NSWindow) {
        guard let index = openWindowsOldestFirst.firstIndex(where: { $0.window === window }) else { return }
        openWindowsOldestFirst[index].isKeptOnTop = isKeptOnTop
        if !window.styleMask.contains(.fullScreen) { window.setAboveOtherApps(isKeptOnTop) }
    }

    /// AppKit doesn't let a window above the normal level leave full screen.
    private func lowerInFullScreen(_ window: NSWindow) {
        if isKeptOnTop(window) { window.setAboveOtherApps(false) }
    }

    private func raiseAfterFullScreen(_ window: NSWindow) {
        if isKeptOnTop(window) { window.setAboveOtherApps(true) }
    }

    private func windowCameToFront(_ window: NSWindow) {
        guard isOpen(window) else { return }
        frontWindow = window
        publishFrontWindow()
    }

    private func windowWillClose(_ window: NSWindow) {
        guard isOpen(window) else { return }
        openWindowsOldestFirst.removeAll { $0.window == nil || $0.window === window }
        if frontWindow === window {
            frontWindow = nil
            publishFrontWindow()
        }
        saveChoiceForNextLaunch()
    }

    /// Sparkle's windows and file panels open at the normal level, out of sight under a window kept on top.
    private func showAboveWindowsKeptOnTop(_ window: NSWindow) {
        guard !isOpen(window), window.level == .normal, window.sheetParent == nil,
            openWindowsOldestFirst.contains(where: { $0.window != nil && $0.isKeptOnTop })
        else { return }
        window.level = .floating
    }

    /// The next launch puts every window's tabs in one window, which stands in for the oldest one.
    private func saveChoiceForNextLaunch() {
        guard let oldestWorkspaceWindow = openWindowsOldestFirst.first(where: { $0.kind == .workspace && $0.window != nil }),
            oldestWorkspaceWindow.isKeptOnTop != userDefaults.bool(forKey: Self.savedChoiceKey)
        else { return }
        userDefaults.set(oldestWorkspaceWindow.isKeptOnTop, forKey: Self.savedChoiceKey)
    }

    private func publishFrontWindow() {
        let isKeptOnTop = frontWindow.map(isKeptOnTop)
        if isFrontWindowKeptOnTop != isKeptOnTop { isFrontWindowKeptOnTop = isKeptOnTop }
    }

    private func isOpen(_ window: NSWindow) -> Bool {
        openWindowsOldestFirst.contains { $0.window === window }
    }

    private func observe(_ name: Notification.Name, _ handle: @escaping (NSWindow) -> Void) {
        NotificationCenter.default.publisher(for: name)
            .compactMap { $0.object as? NSWindow }
            .sink(receiveValue: handle)
            .store(in: &observations)
    }
}
