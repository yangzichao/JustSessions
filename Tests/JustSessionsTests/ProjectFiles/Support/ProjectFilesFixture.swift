import Foundation

@testable import JustSessions

struct ProjectFilesFixture {
    let folder: URL

    init() throws {
        folder = try makeTemporaryDirectory()
    }

    var path: String { folder.path }

    func remove() {
        try? FileManager.default.removeItem(at: folder)
    }

    @discardableResult
    func write(_ text: String, to relativePath: String) throws -> URL {
        try write(Data(text.utf8), to: relativePath)
    }

    @discardableResult
    func write(_ data: Data, to relativePath: String) throws -> URL {
        let fileURL = folder.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL)
        return fileURL
    }

    func makeFolder(_ relativePath: String) throws {
        try FileManager.default.createDirectory(
            at: folder.appendingPathComponent(relativePath), withIntermediateDirectories: true)
    }

    func link(_ relativePath: String, to destination: String) throws {
        try FileManager.default.createSymbolicLink(
            atPath: folder.appendingPathComponent(relativePath).path, withDestinationPath: destination)
    }

    static let localShellRunner = RemoteHostCommandRunner { _, command, timeout in
        BoundedProcessRunner.result(ofExecutable: "/bin/sh", arguments: ["-c", command], timeout: timeout)
    }
}
