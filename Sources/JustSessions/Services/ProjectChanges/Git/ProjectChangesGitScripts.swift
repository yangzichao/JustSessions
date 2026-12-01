import Foundation

/// POSIX `sh` scripts, run the same on this Mac and over SSH, whatever the login shell is.
enum ProjectChangesGitScripts {
    static let outputStartMarker = "justsessions-git-changes"
    static let lineCountsMarker = "justsessions-git-line-counts"
    static let missingFolderExitStatus: Int32 = 3
    static let gitMissingExitStatus: Int32 = 4
    static let notRepositoryExitStatus: Int32 = 5
    static let statusByteLimit = 2_000_000

    /// Optional locks off, so reading the status never takes `index.lock` from a CLI committing at the same time.
    /// macOS's `/usr/bin/git` without the Command Line Tools is a stub that opens an installer, so it counts as no Git.
    private static let repositoryOpening = """
        export GIT_OPTIONAL_LOCKS=0
        cd -- "$1" 2>/dev/null || exit \(missingFolderExitStatus)
        git_path=$(command -v git) || exit \(gitMissingExitStatus)
        if [ "$git_path" = /usr/bin/git ] && [ -x /usr/bin/xcode-select ] && ! /usr/bin/xcode-select -p >/dev/null 2>&1; then
          exit \(gitMissingExitStatus)
        fi
        top=$(git rev-parse --show-toplevel 2>/dev/null) || exit \(notRepositoryExitStatus)
        cd -- "$top" || exit \(notRepositoryExitStatus)
        base=$(git rev-parse --verify --quiet HEAD) || base=$(git hash-object -t tree /dev/null)

        """

    /// Arguments: the project's folder.
    static let statusScript =
        repositoryOpening + """
            printf '%s\\n%s\\n' \(outputStartMarker) "$top"
            git status --porcelain=v2 --branch -z --untracked-files=all 2>/dev/null | head -c \(statusByteLimit)
            printf '\\0%s\\0' \(lineCountsMarker)
            git diff --numstat -z -M --no-ext-diff "$base" 2>/dev/null
            """

    /// Arguments: the repository's top folder, the file's path in it, the path it was renamed from or an empty
    /// string, and `untracked` for a file Git doesn't track yet.
    static let diffScript =
        repositoryOpening + """
            printf '%s\\n' \(outputStartMarker)
            if [ "$4" = untracked ]; then
              git diff --no-index --no-color --no-ext-diff --no-textconv -- /dev/null "$2" 2>/dev/null
            elif [ -n "$3" ]; then
              git diff --no-color --no-ext-diff --no-textconv -M "$base" -- "$3" "$2" 2>/dev/null
            else
              git diff --no-color --no-ext-diff --no-textconv "$base" -- "$2" 2>/dev/null
            fi | head -c \(ProjectFileDiff.byteLimit + 1)
            """

    static func diffArguments(for change: ProjectChange, inRepository repositoryPath: String) -> [String] {
        [repositoryPath, change.path, change.originalPath ?? "", change.kind == .untracked ? "untracked" : ""]
    }

    static func remoteCommand(_ script: String, arguments: [String]) -> String {
        (["sh", "-c", ShellQuoting.quoted(script), "sh"] + arguments.map(ShellQuoting.quoted)).joined(separator: " ")
    }
}
