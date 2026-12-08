import Foundation
import Network

@MainActor
final class NetworkPathWatcher {
    var onPathChanged: (() -> Void)?
    private var monitor: NWPathMonitor?
    private var lastPathDescription: String?

    func start() {
        guard monitor == nil else { return }
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let description = "\(path.status) \(path.availableInterfaces.map(\.name).sorted())"
            MainActor.assumeIsolated { self?.handlePath(description: description) }
        }
        monitor.start(queue: .main)
        self.monitor = monitor
    }

    func stop() {
        monitor?.cancel()
        monitor = nil
        lastPathDescription = nil
    }

    private func handlePath(description: String) {
        defer { lastPathDescription = description }
        guard let lastPathDescription, lastPathDescription != description else { return }
        onPathChanged?()
    }
}
