import Foundation

enum RemoteProjectFileReading {
    static let outputStartMarker = "justsessions-file-bytes"
    static let missingFileExitStatus: Int32 = 3

    static func bytes(
        of path: String, upTo byteLimit: Int, on destination: String, runner: RemoteHostCommandRunner
    ) throws -> ProjectFileBytes {
        let timeout = byteLimit > ProjectFilePreviewContent.textByteLimit ? 120.0 : 30.0
        guard let result = runner.run(destination, command(reading: path, upTo: byteLimit), timeout) else {
            throw ProjectFileReadingError.didNotFinish(host: destination)
        }
        if result.exitStatus == RemoteHostCommandRunner.connectionFailureExitStatus {
            throw ProjectFileReadingError.couldNotConnect(host: destination)
        }
        if result.exitStatus == missingFileExitStatus { throw ProjectFileReadingError.missingFile(path) }
        guard result.exitStatus == 0, let bytes = bytes(inOutput: result.output) else {
            throw ProjectFileReadingError.failed(host: destination, output: result.output)
        }
        return bytes
    }

    /// A POSIX `sh` script: the file's size after the marker, then its first bytes in base64, which `ssh` carries
    /// unchanged. A quoted path keeps a leading `~`, which the script expands itself. macOS's `wc` pads the size with
    /// spaces, which the unquoted `$size` drops.
    static func command(reading path: String, upTo byteLimit: Int) -> String {
        let script = """
            case $1 in "~") set -- "$HOME" "$2" ;; "~/"*) set -- "$HOME/${1#??}" "$2" ;; esac
            [ -f "$1" ] || exit \(missingFileExitStatus)
            size=$(wc -c < "$1") || exit 4
            printf '%s %s\\n' \(outputStartMarker) $size
            head -c "$2" -- "$1" | base64
            """
        return "sh -c \(ShellQuoting.quoted(script)) sh \(ShellQuoting.quoted(path)) \(byteLimit)"
    }

    static func bytes(inOutput output: String) -> ProjectFileBytes? {
        let lines = output.components(separatedBy: "\n")
        let markerPrefix = outputStartMarker + " "
        guard let markerIndex = lines.firstIndex(where: { $0.hasPrefix(markerPrefix) }),
            let byteCount = Int64(lines[markerIndex].dropFirst(markerPrefix.count).trimmingCharacters(in: .whitespaces)),
            let data = Data(base64Encoded: lines[(markerIndex + 1)...].joined(), options: .ignoreUnknownCharacters)
        else { return nil }
        return ProjectFileBytes(data: data, byteCount: max(byteCount, Int64(data.count)))
    }
}
