import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct PairedPhoneFileTests {
    @Test func phonesSaveToAFileOnlyTheOwnerCanRead() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = PairedPhoneFile(url: directory.appendingPathComponent("paired-phones.json"))
        let credentials = PhonePairingCredentials.make()
        let phone = credentials.pairedPhone(
            named: "iPhone", pushRegistration: PhonePushRegistration(deviceToken: "t", environment: .production),
            at: Date(timeIntervalSince1970: 1_800_000_000))
        try file.save([phone])
        #expect(file.load() == [phone])
        let permissions = try FileManager.default.attributesOfItem(atPath: file.url.path)[.posixPermissions] as? Int
        #expect(permissions == 0o600)
        let saved = try String(contentsOf: file.url, encoding: .utf8)
        #expect(!saved.contains(credentials.token))
    }

    @Test func theMacKeyStaysTheSameAcrossLaunches() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = try PhoneAccessMacKey.loadOrCreate(in: directory)
        let second = try PhoneAccessMacKey.loadOrCreate(in: directory)
        #expect(first.publicKey.rawRepresentation == second.publicKey.rawRepresentation)
        let permissions = try FileManager.default.attributesOfItem(atPath: directory.appendingPathComponent("mac-key").path)[
            .posixPermissions]
        #expect(permissions as? Int == 0o600)
    }

    @Test func aMissingFileHasNoPhones() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(PairedPhoneFile(url: directory.appendingPathComponent("none.json")).load().isEmpty)
    }
}
