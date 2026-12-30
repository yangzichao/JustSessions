import Foundation

struct SessionCommandResult: Sendable, Equatable {
    enum ExitStatus: Int32 {
        case succeeded = 0
        case failed = 1
        case wrongUsage = 2
    }

    var output: String?
    var notes: [String] = []
    var exitStatus = ExitStatus.succeeded

    func write() {
        for note in notes { FileHandle.standardError.write(Data((SessionTextFence.printable(note) + "\n").utf8)) }
        if let output { FileHandle.standardOutput.write(Data((output + "\n").utf8)) }
    }
}
