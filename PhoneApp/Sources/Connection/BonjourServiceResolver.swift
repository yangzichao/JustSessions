import Foundation
import Network
import os

struct BonjourResolvedService: Hashable, Sendable {
    let host: String
    let port: UInt16
}

enum BonjourServiceResolver {
    private static let resolveTimeLimit: Duration = .seconds(3)

    static func resolve(_ serviceEndpoint: NWEndpoint) async -> BonjourResolvedService? {
        try? await withTimeLimit(resolveTimeLimit) { try await connectAndReadRemoteAddress(serviceEndpoint) }
    }

    private static func connectAndReadRemoteAddress(_ serviceEndpoint: NWEndpoint) async throws -> BonjourResolvedService {
        let connection = NWConnection(to: serviceEndpoint, using: .tcp)
        let hasResumed = OSAllocatedUnfairLock(initialState: false)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<BonjourResolvedService, any Error>) in
                connection.stateUpdateHandler = { state in
                    let result: Result<BonjourResolvedService, any Error>?
                    switch state {
                    case .ready:
                        result =
                            resolvedService(from: connection.currentPath?.remoteEndpoint).map { .success($0) }
                            ?? .failure(CancellationError())
                    case .failed, .waiting, .cancelled:
                        result = .failure(CancellationError())
                    default:
                        result = nil
                    }
                    guard let result,
                        hasResumed.withLock({ resumed in
                            defer { resumed = true }
                            return !resumed
                        })
                    else { return }
                    connection.cancel()
                    continuation.resume(with: result)
                }
                connection.start(queue: .global(qos: .userInitiated))
            }
        } onCancel: {
            connection.cancel()
        }
    }

    private static func resolvedService(from endpoint: NWEndpoint?) -> BonjourResolvedService? {
        guard case .hostPort(let host, let port) = endpoint else { return nil }
        switch host {
        case .ipv4(let address): return BonjourResolvedService(host: "\(address)", port: port.rawValue)
        case .ipv6(let address): return BonjourResolvedService(host: "\(address)", port: port.rawValue)
        case .name(let name, _): return BonjourResolvedService(host: name, port: port.rawValue)
        @unknown default: return nil
        }
    }
}
