import Foundation

enum PhoneAccessStorageDirectory {
    static func url() throws -> URL {
        let applicationSupport = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let directory =
            applicationSupport
            .appendingPathComponent(AppIdentity.currentBundleIdentifier, isDirectory: true)
            .appendingPathComponent("PhoneAccess", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return directory
    }
}

enum OwnerOnlyFile {
    static func write(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: [.atomic])
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
