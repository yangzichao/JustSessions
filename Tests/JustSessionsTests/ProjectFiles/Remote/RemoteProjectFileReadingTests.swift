import Foundation
import Testing

@testable import JustSessions

struct RemoteProjectFileReadingTests {
    @Test func aSmallFileArrivesWhole() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let fileURL = try project.write("hello\nworld", to: "notes with spaces.txt")

        let bytes = try RemoteProjectFileReading.bytes(
            of: fileURL.path, upTo: ProjectFilePreviewContent.textByteLimit, on: "devbox",
            runner: ProjectFilesFixture.localShellRunner)

        #expect(bytes == ProjectFileBytes(data: Data("hello\nworld".utf8), byteCount: 11))
        #expect(bytes.isWhole)
    }

    @Test func aLargerFileArrivesUpToTheLimitWithItsWholeSize() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let allByteValues = Data((0...255).map { UInt8($0) })
        let fileURL = try project.write(allByteValues + allByteValues, to: "image.bin")

        let bytes = try RemoteProjectFileReading.bytes(
            of: fileURL.path, upTo: 300, on: "devbox", runner: ProjectFilesFixture.localShellRunner)

        #expect(bytes.data == (allByteValues + allByteValues).prefix(300))
        #expect(bytes.byteCount == 512)
        #expect(!bytes.isWhole)
    }

    @Test func aMissingFileOrAFolderIsReportedAsMissing() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        try project.makeFolder("src")

        for path in [project.path + "/gone.md", project.path + "/src"] {
            #expect(throws: ProjectFileReadingError.missingFile(path)) {
                try RemoteProjectFileReading.bytes(of: path, upTo: 10, on: "devbox", runner: ProjectFilesFixture.localShellRunner)
            }
        }
    }

    @Test func aPathStartingWithATildeIsReadFromTheHostsHome() throws {
        let home = try ProjectFilesFixture()
        defer { home.remove() }
        try home.write("today", to: "notes/today.md")
        let runnerWithThatHome = RemoteHostCommandRunner { _, command, timeout in
            BoundedProcessRunner.result(
                ofExecutable: "/usr/bin/env", arguments: ["HOME=\(home.path)", "/bin/sh", "-c", command], timeout: timeout)
        }

        let bytes = try RemoteProjectFileReading.bytes(of: "~/notes/today.md", upTo: 10, on: "devbox", runner: runnerWithThatHome)

        #expect(bytes == ProjectFileBytes(data: Data("today".utf8), byteCount: 5))
        #expect(throws: ProjectFileReadingError.missingFile("~")) {
            try RemoteProjectFileReading.bytes(of: "~", upTo: 10, on: "devbox", runner: runnerWithThatHome)
        }
    }

    @Test func theSizeIsReadPastAProfileLineAndPaddingAndTheBase64AcrossWrappedLines() {
        let output = "Last login: today\n\(RemoteProjectFileReading.outputStartMarker)       11\naGVsbG8K\nd29ybGQ=\n"

        let bytes = RemoteProjectFileReading.bytes(inOutput: output)

        #expect(bytes == ProjectFileBytes(data: Data("hello\nworld".utf8), byteCount: 11))
    }

    @Test func connectionFailuresSayWhatHappened() {
        let recorder = RemoteCommandRecorder()

        #expect(throws: ProjectFileReadingError.couldNotConnect(host: "devbox")) {
            try RemoteProjectFileReading.bytes(
                of: "/srv/a.md", upTo: 10, on: "devbox",
                runner: recorder.runner(answering: (RemoteHostCommandRunner.connectionFailureExitStatus, "")))
        }
        #expect(throws: ProjectFileReadingError.didNotFinish(host: "devbox")) {
            try RemoteProjectFileReading.bytes(of: "/srv/a.md", upTo: 10, on: "devbox", runner: recorder.runner(answering: nil))
        }
    }
}
