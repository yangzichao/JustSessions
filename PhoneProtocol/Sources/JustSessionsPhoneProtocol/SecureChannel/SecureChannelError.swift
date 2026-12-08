public enum SecureChannelError: Error, Equatable, Sendable {
    case unsupportedVersion
    case malformedKey
    case malformedNonce
    case frameRejected
    case emptyFrame
    case unknownFrameKind
}
