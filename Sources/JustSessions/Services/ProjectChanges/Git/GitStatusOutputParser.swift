import Foundation

enum GitStatusOutputParser {
    static func changes(inOutput output: String) -> ProjectChanges? {
        guard let startRange = output.range(of: ProjectChangesGitScripts.outputStartMarker + "\n") else { return nil }
        let afterMarker = output[startRange.upperBound...]
        guard let repositoryPathEnd = afterMarker.firstIndex(of: "\n") else { return nil }
        let repositoryPath = String(afterMarker[..<repositoryPathEnd])
        let sections = afterMarker[afterMarker.index(after: repositoryPathEnd)...]
        guard let separatorRange = sections.range(of: "\0" + ProjectChangesGitScripts.lineCountsMarker + "\0") else { return nil }
        let statusSection = String(sections[..<separatorRange.lowerBound])
        let lineCountsSection = String(sections[separatorRange.upperBound...])

        var statusRecords = statusSection.components(separatedBy: "\0")
        let statusWasCut = statusSection.utf8.count >= ProjectChangesGitScripts.statusByteLimit
        if statusWasCut { statusRecords.removeLast() }
        let status = parseStatus(statusRecords)
        let lineCounts = parseLineCounts(lineCountsSection.components(separatedBy: "\0"))
        let changes = status.changes.prefix(ProjectChanges.shownChangeLimit).map { change in
            var counted = change
            counted.lineCounts = lineCounts[change.path] ?? nil
            return counted
        }
        return ProjectChanges(
            repositoryPath: repositoryPath, branch: status.branch, ahead: status.ahead, behind: status.behind, changes: changes,
            hasMoreChanges: statusWasCut || status.changes.count > ProjectChanges.shownChangeLimit)
    }

    private struct Status {
        var branch = ProjectChanges.Branch.named("")
        var ahead: Int?
        var behind: Int?
        var changes: [ProjectChange] = []
    }

    private static func parseStatus(_ records: [String]) -> Status {
        var status = Status()
        var commit = ""
        var headName = ""
        var recordIndex = 0
        while recordIndex < records.count {
            let record = records[recordIndex]
            recordIndex += 1
            if record.hasPrefix("# branch.oid ") {
                commit = String(record.dropFirst("# branch.oid ".count))
            } else if record.hasPrefix("# branch.head ") {
                headName = String(record.dropFirst("# branch.head ".count))
            } else if record.hasPrefix("# branch.ab ") {
                let counts = record.dropFirst("# branch.ab ".count).split(separator: " ")
                if counts.count == 2 {
                    status.ahead = Int(counts[0].dropFirst())
                    status.behind = Int(counts[1].dropFirst())
                }
            } else if record.hasPrefix("1 ") {
                let fields = record.split(separator: " ", maxSplits: 8, omittingEmptySubsequences: false)
                guard fields.count == 9 else { continue }
                status.changes.append(ProjectChange(path: String(fields[8]), kind: kind(ofOrdinaryChange: fields[1])))
            } else if record.hasPrefix("2 ") {
                let fields = record.split(separator: " ", maxSplits: 9, omittingEmptySubsequences: false)
                guard fields.count == 10, recordIndex < records.count else { continue }
                let originalPath = records[recordIndex]
                recordIndex += 1
                let kind: ProjectChange.Kind =
                    fields[8].hasPrefix("C") ? .copied(from: originalPath) : .renamed(from: originalPath)
                status.changes.append(ProjectChange(path: String(fields[9]), kind: kind))
            } else if record.hasPrefix("u ") {
                let fields = record.split(separator: " ", maxSplits: 10, omittingEmptySubsequences: false)
                guard fields.count == 11 else { continue }
                status.changes.append(ProjectChange(path: String(fields[10]), kind: .conflicted))
            } else if record.hasPrefix("? ") {
                status.changes.append(ProjectChange(path: String(record.dropFirst(2)), kind: .untracked))
            }
        }
        if commit == "(initial)" {
            status.branch = .unborn(headName)
        } else if headName == "(detached)" {
            status.branch = .detached(commit: String(commit.prefix(7)))
        } else {
            status.branch = .named(headName)
        }
        return status
    }

    /// Compared with the last commit, a file added in the index and changed again is still added.
    private static func kind(ofOrdinaryChange stagedAndUnstaged: Substring) -> ProjectChange.Kind {
        if stagedAndUnstaged.contains("D") { return .deleted }
        if stagedAndUnstaged.contains("A") { return .added }
        if stagedAndUnstaged.contains("T") { return .typeChanged }
        return .modified
    }

    /// Nil counts for a binary file, which `--numstat` writes as `-`. A rename's record has an empty path, followed by
    /// the old and new paths as records of their own.
    private static func parseLineCounts(_ records: [String]) -> [String: ProjectChange.LineCounts?] {
        var lineCounts: [String: ProjectChange.LineCounts?] = [:]
        var recordIndex = 0
        while recordIndex < records.count {
            let fields = records[recordIndex].split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false)
            recordIndex += 1
            guard fields.count == 3 else { continue }
            var path = String(fields[2])
            if path.isEmpty {
                guard recordIndex + 1 < records.count else { break }
                path = records[recordIndex + 1]
                recordIndex += 2
            }
            if let added = Int(fields[0]), let removed = Int(fields[1]) {
                lineCounts[path] = ProjectChange.LineCounts(added: added, removed: removed)
            } else {
                lineCounts[path] = .some(nil)
            }
        }
        return lineCounts
    }
}
