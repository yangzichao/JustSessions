import Foundation

@testable import JustSessions

/// `codex delete --force` as Codex 0.178 does it: every rollout of the thread goes, in either form, unless a fork still
/// continues one of them.
enum StandInCodexDelete {
    private static let forksFileName = "forks"

    static let script = #"""
        #!/bin/sh
        PATH=/usr/bin:/bin
        [ "$1 $2" = "delete --force" ] || exit 64
        sessions="${CODEX_HOME:-$HOME/.codex}/sessions"
        printf '%s\n' "$3" >> "$sessions/../deleted"
        rollouts_of() { find "$sessions" "$sessions/../archived_sessions" -name "rollout-*-$1.jsonl" -o -name "rollout-*-$1.jsonl.zst" -o -name "rollout-*-$1_*" 2>/dev/null; }
        while read -r fork parent; do
            if [ "$parent" = "$3" ] && [ -n "$(rollouts_of "$fork")" ]; then
                echo "Error: failed to delete session" >&2
                exit 1
            fi
        done < "$sessions/../forks"
        rollouts_of "$3" | while read -r rollout; do rm -f "$rollout"; done
        """#

    @discardableResult
    static func install(in home: CodexThreadHome, forks: [(fork: CodexThreadHome.Rollout, parent: CodexThreadHome.Rollout)] = []) throws
        -> URL
    {
        let lines = forks.map { "\($0.fork.threadID) \($0.parent.threadID)\n" }.joined()
        try lines.write(to: home.codexDirectory.appendingPathComponent(forksFileName), atomically: true, encoding: .utf8)
        let folder = home.root.appendingPathComponent("bin")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try writeExecutableScript(script, to: folder.appendingPathComponent("codex"))
    }

    static func threadsAskedToDelete(in home: CodexThreadHome) -> [String] {
        let file = home.codexDirectory.appendingPathComponent("deleted")
        return ((try? String(contentsOf: file, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init)
    }
}
