import Darwin
import Foundation

enum RegularFileOpening {
    /// Checking the URL then opening it can still block if a file is replaced by a FIFO between those calls.
    static func open(_ file: URL) -> FileHandle? {
        let descriptor = Darwin.open(file.path, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC)
        guard descriptor >= 0 else { return nil }
        var info = stat()
        guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
            close(descriptor)
            return nil
        }
        return FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    }
}
