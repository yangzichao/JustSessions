import Foundation

enum RemoteProjectFolderListing {
    static let outputStartMarker = "justsessions-folder-listing"
    static let missingFolderExitStatus: Int32 = 3
    static let timeout: TimeInterval = 30

    static func children(of folderPath: String, on destination: String, runner: RemoteHostCommandRunner) throws -> [ProjectFileEntry] {
        guard let result = runner.run(destination, command(listing: folderPath), timeout) else {
            throw ProjectFolderListingError.didNotFinish(host: destination)
        }
        if result.exitStatus == RemoteHostCommandRunner.connectionFailureExitStatus {
            throw ProjectFolderListingError.couldNotConnect(host: destination)
        }
        if result.exitStatus == missingFolderExitStatus { throw ProjectFolderListingError.missingFolder(folderPath) }
        guard result.exitStatus == 0, let entries = entries(inOutput: result.output, folderPath: folderPath) else {
            throw ProjectFolderListingError.failed(host: destination, output: result.output)
        }
        return entries
    }

    /// A POSIX `sh` script, so it runs the same whatever the host's login shell is. `[ -d ]` follows a link, so a link
    /// to a folder lists as one; an unmatched glob stays as written and fails both tests.
    static func command(listing folderPath: String) -> String {
        let script = """
            cd -- "$1" || exit \(missingFolderExitStatus)
            printf '%s\\n' \(outputStartMarker)
            for name in .* *; do
              case $name in .|..) continue ;; esac
              if [ -d "$name" ]; then printf 'd/%s\\n' "$name"
              elif [ -e "$name" ] || [ -L "$name" ]; then printf 'f/%s\\n' "$name"
              fi
            done
            """
        return "sh -c \(ShellQuoting.quoted(script)) sh \(ShellQuoting.quoted(folderPath))"
    }

    /// The lines after the marker; a shell profile may print lines of its own first.
    static func entries(inOutput output: String, folderPath: String) -> [ProjectFileEntry]? {
        let lines = output.components(separatedBy: "\n")
        guard let markerIndex = lines.firstIndex(of: outputStartMarker) else { return nil }
        return lines[(markerIndex + 1)...].compactMap { line in
            let name = String(line.dropFirst(2))
            guard !name.isEmpty else { return nil }
            if line.hasPrefix("d/") { return ProjectFileEntry(name: name, inFolder: folderPath, isFolder: true) }
            if line.hasPrefix("f/") { return ProjectFileEntry(name: name, inFolder: folderPath, isFolder: false) }
            return nil
        }
    }
}
