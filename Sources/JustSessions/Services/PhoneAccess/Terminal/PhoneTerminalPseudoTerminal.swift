import Darwin
import Foundation
import JustSessionsPhoneProtocol

final class PhoneTerminalPseudoTerminal: @unchecked Sendable {
    private let childProcessID: pid_t
    private let masterDescriptor: Int32
    let clientTTYPath: String?
    private let readSource: DispatchSourceRead
    private let terminationLock = NSLock()
    private var isTerminated = false

    init?(
        server: ThisMacTmuxServer,
        sessionName: String,
        ignoresSize: Bool,
        size: PhoneTerminalSize,
        queue: DispatchQueue,
        onOutput: @escaping @Sendable (Data) -> Void,
        onExit: @escaping @Sendable () -> Void
    ) {
        let attachFlags = ignoresSize ? ["-f", "ignore-size"] : []
        let arguments =
            [server.executablePath, "-L", ThisMacTmuxServer.socketName, "-u"]
            + ["attach-session"] + attachFlags + ["-t", "=\(sessionName)"]
        var environment = server.runtimeEnvironment(from: server.environment)
        environment["TERM"] = "xterm-256color"
        environment["LANG"] = environment["LANG"] ?? "en_US.UTF-8"
        environment["HOME"] = environment["HOME"] ?? NSHomeDirectory()
        environment["TMUX"] = nil
        environment["TMUX_PANE"] = nil
        guard
            let spawned = Self.forkAndExec(
                arguments: arguments,
                environment: environment.map { "\($0.key)=\($0.value)" },
                size: size
            )
        else { return nil }
        childProcessID = spawned.processID
        masterDescriptor = spawned.masterDescriptor
        clientTTYPath = ptsname(spawned.masterDescriptor).map { String(cString: $0) }

        let descriptor = spawned.masterDescriptor
        let source = DispatchSource.makeReadSource(fileDescriptor: descriptor, queue: queue)
        readSource = source
        source.setEventHandler { [source] in
            var buffer = [UInt8](repeating: 0, count: 16 * 1024)
            let count = read(descriptor, &buffer, buffer.count)
            if count > 0 {
                onOutput(Data(buffer[0..<count]))
            } else {
                source.cancel()
                onExit()
            }
        }
        source.resume()
    }

    func write(_ data: Data) {
        data.withUnsafeBytes { rawBuffer in
            guard let base = rawBuffer.baseAddress else { return }
            var offset = 0
            while offset < rawBuffer.count {
                let written = Darwin.write(masterDescriptor, base + offset, rawBuffer.count - offset)
                if written <= 0 { return }
                offset += written
            }
        }
    }

    func resize(to size: PhoneTerminalSize) {
        var windowSize = Self.windowSize(size)
        _ = ioctl(masterDescriptor, TIOCSWINSZ, &windowSize)
    }

    func terminate() {
        terminationLock.lock()
        defer { terminationLock.unlock() }
        guard !isTerminated else { return }
        isTerminated = true
        readSource.cancel()
        kill(childProcessID, SIGHUP)
        close(masterDescriptor)
        let processID = childProcessID
        DispatchQueue.global(qos: .utility).async {
            var status: Int32 = 0
            waitpid(processID, &status, 0)
        }
    }

    // tmux asks the terminal for its size (CSI 18 t) when the pty has no pixel size, and the phone answers with the grid
    // it had before the resize reached it, which overrides the right size. Any pixel size stops the question.
    private static let nominalCellWidthPixels = 16
    private static let nominalCellHeightPixels = 32

    private static func windowSize(_ size: PhoneTerminalSize) -> winsize {
        let columns = max(size.columns, 1)
        let rows = max(size.rows, 1)
        return winsize(
            ws_row: UInt16(clamping: rows),
            ws_col: UInt16(clamping: columns),
            ws_xpixel: UInt16(clamping: columns * nominalCellWidthPixels),
            ws_ypixel: UInt16(clamping: rows * nominalCellHeightPixels))
    }

    private static func forkAndExec(
        arguments: [String], environment: [String], size: PhoneTerminalSize
    ) -> (processID: pid_t, masterDescriptor: Int32)? {
        let argumentPointers = arguments.map { strdup($0) } + [nil]
        let environmentPointers = environment.map { strdup($0) } + [nil]
        defer {
            for pointer in argumentPointers + environmentPointers { free(pointer) }
        }
        var initialSize = windowSize(size)
        var masterDescriptor: Int32 = -1
        let processID = forkpty(&masterDescriptor, nil, nil, &initialSize)
        if processID < 0 { return nil }
        if processID == 0 {
            argumentPointers.withUnsafeBufferPointer { argv in
                environmentPointers.withUnsafeBufferPointer { envp in
                    _ = execve(argv[0], argv.baseAddress, envp.baseAddress)
                }
            }
            _exit(127)
        }
        return (processID, masterDescriptor)
    }
}
