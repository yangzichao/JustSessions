import Foundation

@testable import JustSessions

/// A raw-input CLI stand-in that asks for the keyboard mode an agent asks for and records every byte after
/// `startOfKeys`, which comes after the terminal's own replies. `endOfKey` follows each key, so one that goes wrong is
/// told from its neighbors.
enum TmuxKeyCombinationReader {
    static let startOfKeys = "{{keys}}"
    static let endOfKey = "{;}"
    static let readyText = "KEY_READER_READY"

    /// Claude Code, Codex, Pi, and Antigravity ask for 2, and OpenCode for 1.
    static let modifyOtherKeysModesAgentsAskFor = [2, 1]

    static let script = #"""
        #!/usr/bin/python3
        import os
        import pathlib
        import tty

        tty.setraw(0)
        os.write(1, f"\x1b[>4;{os.environ['MODIFY_OTHER_KEYS']}m".encode())
        key_log = pathlib.Path(os.environ["KEY_LOG"])
        key_log.write_bytes(b"")
        os.write(1, b"KEY_READER_READY")
        start = b"{{keys}}"
        received = b""
        while True:
            chunk = os.read(0, 65536)
            if not chunk:
                break
            received += chunk
            if start in received:
                key_log.write_bytes(received.split(start, 1)[1])
        """#

    static func keys(in log: Data) -> [String] {
        String(decoding: log, as: UTF8.self).components(separatedBy: endOfKey).dropLast()
    }
}
