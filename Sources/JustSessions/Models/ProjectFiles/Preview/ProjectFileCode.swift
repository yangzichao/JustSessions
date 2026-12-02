import SyntaxTint

struct ProjectFileCode: Equatable, Sendable {
    let text: String
    let tokens: [SyntaxToken]
}
