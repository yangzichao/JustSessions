import CryptoKit
import Foundation

public enum PhoneAccessConstants {
    public static let protocolVersion = 1
    public static let defaultPort: UInt16 = 47800
    public static let bonjourServiceType = "_justsessions._tcp"
}

extension PhoneAccessConstants {
    public static let bonjourMacKeyRecordName = "id"

    public static func bonjourMacKeyRecordValue(macPublicKey: Data) -> String {
        Data(SHA256.hash(data: macPublicKey).prefix(8)).base64URLEncodedString
    }
}
