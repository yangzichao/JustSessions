import Foundation

struct BlockedSessionLocation: Equatable {
    let location: URL

    init?(_ location: URL) {
        let descriptor = open(location.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC)
        guard descriptor < 0 else {
            close(descriptor)
            return nil
        }
        guard errno == EPERM || errno == EACCES else { return nil }
        self.location = location
    }

    var reason: String {
        "this command isn’t allowed to read \((location.path as NSString).abbreviatingWithTildeInPath). An agent’s sandbox can block it."
    }
}
