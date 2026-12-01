import Foundation

struct GitRepositoryFixture {
    let folder: URL

    /// Git reports the top folder with links resolved, such as `/private/var` for `/var`, which Foundation's
    /// `resolvingSymlinksInPath()` turns back into `/var`.
    var resolvedPath: String {
        guard let resolved = realpath(folder.path, nil) else { return folder.path }
        defer { free(resolved) }
        return String(cString: resolved)
    }

    init() throws {
        folder = try makeTemporaryDirectory()
        try git("init", "-q", "-b", "main")
        try git("config", "user.email", "tests@example.com")
        try git("config", "user.name", "Tests")
        try git("config", "commit.gpgsign", "false")
    }

    func write(_ text: String, to relativePath: String) throws {
        let file = folder.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    func write(_ bytes: [UInt8], to relativePath: String) throws {
        try Data(bytes).write(to: folder.appendingPathComponent(relativePath))
    }

    func remove(_ relativePath: String) throws {
        try FileManager.default.removeItem(at: folder.appendingPathComponent(relativePath))
    }

    func commitAll(_ message: String = "Commit") throws {
        try git("add", "-A")
        try git("commit", "-q", "-m", message)
    }

    @discardableResult
    func git(_ arguments: String...) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git"] + arguments
        process.currentDirectoryURL = folder
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let text = String(decoding: data, as: UTF8.self)
        guard process.terminationStatus == 0 else { throw GitFailure(arguments: arguments, output: text) }
        return text
    }

    func delete() {
        try? FileManager.default.removeItem(at: folder)
    }

    struct GitFailure: Error, CustomStringConvertible {
        let arguments: [String]
        let output: String

        var description: String { "git \(arguments.joined(separator: " ")) failed: \(output)" }
    }
}
