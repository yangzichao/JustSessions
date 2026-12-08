import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Network

final class PhoneAccessListener: @unchecked Sendable {
    enum Status: Equatable, Sendable {
        case starting
        case listening
        case failed(String)
    }

    private let listener: NWListener
    private let macKey: Curve25519.KeyAgreement.PrivateKey
    private let queue = DispatchQueue(label: "dev.zichaoyang.justsessions.phone-access")

    init(port: UInt16, macName: String, macKey: Curve25519.KeyAgreement.PrivateKey, advertisesOnBonjour: Bool = true) throws {
        let parameters = NWParameters.tcp
        let webSocketOptions = NWProtocolWebSocket.Options()
        webSocketOptions.autoReplyPing = true
        webSocketOptions.maximumMessageSize = PhoneAccessConnection.maximumMessageByteCount
        parameters.defaultProtocolStack.applicationProtocols.insert(webSocketOptions, at: 0)
        parameters.allowLocalEndpointReuse = true
        listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: port) ?? .any)
        if advertisesOnBonjour {
            let macKeyRecord = PhoneAccessConstants.bonjourMacKeyRecordValue(macPublicKey: macKey.publicKey.rawRepresentation)
            listener.service = NWListener.Service(
                name: macName,
                type: PhoneAccessConstants.bonjourServiceType,
                txtRecord: NWTXTRecord([PhoneAccessConstants.bonjourMacKeyRecordName: macKeyRecord])
            )
        }
        self.macKey = macKey
    }

    func start(
        onStatus: @escaping @Sendable (Status) -> Void,
        onConnection: @escaping @Sendable (PhoneAccessConnection) -> Void
    ) {
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready: onStatus(.listening)
            case .failed(let error): onStatus(.failed(error.localizedDescription))
            case .waiting(let error): onStatus(.failed(error.localizedDescription))
            default: break
            }
        }
        listener.newConnectionHandler = { [macKey, queue] connection in
            onConnection(PhoneAccessConnection(connection: connection, macKey: macKey, queue: queue))
        }
        listener.start(queue: queue)
    }

    var port: UInt16? {
        listener.port?.rawValue
    }

    func stop() {
        listener.cancel()
    }
}
