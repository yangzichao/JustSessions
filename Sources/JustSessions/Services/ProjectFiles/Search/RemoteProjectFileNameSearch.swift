import Foundation

enum RemoteProjectFileNameSearch {
    static let outputStartMarker = "justsessions-file-search"
    static let timeout: TimeInterval = 30

    static func results(
        forFilesNamedLike query: String, in projectPath: String, on destination: String, runner: RemoteHostCommandRunner
    ) throws -> ProjectFileNameSearchResults {
        guard let result = runner.run(destination, command(searchingFor: query, in: projectPath), timeout) else {
            throw ProjectFolderListingError.didNotFinish(host: destination)
        }
        if result.exitStatus == RemoteHostCommandRunner.connectionFailureExitStatus {
            throw ProjectFolderListingError.couldNotConnect(host: destination)
        }
        if result.exitStatus == RemoteProjectFolderListing.missingFolderExitStatus {
            throw ProjectFolderListingError.missingFolder(projectPath)
        }
        guard result.exitStatus == 0, let matches = matches(inOutput: result.output, projectPath: projectPath) else {
            throw ProjectFolderListingError.failed(host: destination, output: result.output)
        }
        return ProjectFileNameSearchResults(query: query, foundMatches: matches)
    }

    /// A POSIX `sh` script around `find`, whose `-iname` and `-prune` GNU and BSD `find` share. `head` ends the search
    /// once it has one match more than the reader lists.
    static func command(searchingFor query: String, in projectPath: String) -> String {
        let prunedNames = ProjectFileNameSearchResults.skippedFolderNames.sorted()
            .map { "-name \(ShellQuoting.quoted($0))" }
            .joined(separator: " -o ")
        let script = """
            cd -- "$1" || exit \(RemoteProjectFolderListing.missingFolderExitStatus)
            printf '%s\\n' \(outputStartMarker)
            find . \\( \(prunedNames) \\) -prune -o ! -type d -iname "$2" -print 2>/dev/null | head -n \(ProjectFileNameSearchResults.matchLimit + 1)
            """
        return "sh -c \(ShellQuoting.quoted(script)) sh \(ShellQuoting.quoted(projectPath)) \(ShellQuoting.quoted(namePattern(for: query)))"
    }

    static func namePattern(for query: String) -> String {
        let escapedQuery = query.reduce(into: "") { pattern, character in
            if "*?[]\\".contains(character) { pattern.append("\\") }
            pattern.append(character)
        }
        return "*\(escapedQuery)*"
    }

    static func matches(inOutput output: String, projectPath: String) -> [ProjectFileEntry]? {
        let lines = output.components(separatedBy: "\n")
        guard let markerIndex = lines.firstIndex(of: outputStartMarker) else { return nil }
        return lines[(markerIndex + 1)...].compactMap { line in
            guard line.hasPrefix("./") else { return nil }
            let relativePath = String(line.dropFirst(2))
            return ProjectFileEntry(
                name: (relativePath as NSString).lastPathComponent, path: ProjectFilePath.child(named: relativePath, in: projectPath),
                isFolder: false)
        }
    }
}
