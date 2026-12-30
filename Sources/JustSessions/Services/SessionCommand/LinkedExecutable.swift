import Foundation

enum LinkedExecutable {
    /// Started through a symbolic link, `Bundle.main` is the link's folder, without the app's settings or its tmux.
    static func restartFromItsAppIfNeeded(arguments: [String]) {
        guard SessionCommand.packagedExecutablePath == nil, let path = Bundle.main.executablePath,
            let target = target(ofLinkAt: path)
        else { return }
        var argumentPointers = arguments.map { strdup($0) }
        argumentPointers.append(nil)
        execv(target, &argumentPointers)
        for pointer in argumentPointers { free(pointer) }
    }

    static func target(ofLinkAt path: String) -> String? {
        guard let resolvedPath = realpath(path, nil) else { return nil }
        defer { free(resolvedPath) }
        let target = String(cString: resolvedPath)
        return target == path ? nil : target
    }
}
