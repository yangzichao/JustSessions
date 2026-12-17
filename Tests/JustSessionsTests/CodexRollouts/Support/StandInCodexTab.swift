import Foundation

@testable import JustSessions

/// `codex resume` and `codex fork` as a tab runs them. Like Codex 0.178, it makes a compressed rollout plain before it
/// writes to it, and keeps the rollout it writes to open.
enum StandInCodexTab {
    private static let plainFolderName = "plain"
    private static let newForkFolderName = "new-fork"

    static let script = #"""
        #!/bin/sh
        PATH=/usr/bin:/bin
        action=resume
        for argument in "$@"; do
            case "$argument" in
                fork) action=fork ;;
                ????????-????-????-????-????????????) session_id="$argument" ;;
            esac
        done
        sessions="$HOME/.codex/sessions"
        if [ "$action" = fork ]; then
            rollout="$sessions/$(ls "$HOME/new-fork")"
            cp "$HOME/new-fork/"* "$rollout"
        else
            rollout=$(find "$sessions" -name "rollout-*-$session_id*" | sort | tail -n 1)
            case "$rollout" in
                *.zst)
                    plain="${rollout%.zst}"
                    cp "$HOME/plain/$(basename "$plain")" "$plain"
                    rm -f "$rollout"
                    rollout="$plain"
                    ;;
            esac
        fi
        exec 3>>"$rollout"
        while IFS= read -r line; do
            [ "$line" = /exit ] && exit 0
            cat "$HOME/next-turn" >&3
        done
        """#

    static func keepPlainCopy(of rollout: CodexThreadHome.Rollout, in home: CodexThreadHome) throws {
        let name = CodexRolloutFile.plainForm(of: rollout.file).lastPathComponent
        try write(rollout.lines, to: home.root.appendingPathComponent("\(plainFolderName)/\(name)"))
    }

    static func holdBackUntilForking(_ fork: CodexThreadHome.Rollout, in home: CodexThreadHome) throws {
        try write(fork.lines, to: home.root.appendingPathComponent("\(newForkFolderName)/\(fork.file.lastPathComponent)"))
        try FileManager.default.removeItem(at: fork.file)
    }

    static func setNextTurn(_ lines: [CodexThreadLine], startingAt ordinal: Int, in home: CodexThreadHome) throws {
        try write(
            lines.enumerated().map { Data($1.text(ordinal: ordinal + $0).utf8) }, to: home.root.appendingPathComponent("next-turn"))
    }

    private static func write(_ lines: [Data], to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(lines.joined()).write(to: file)
    }
}
