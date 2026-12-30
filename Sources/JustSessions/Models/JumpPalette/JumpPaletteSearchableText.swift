import Foundation

struct JumpPaletteSearchableText: Equatable {
    let title: String
    let projectName: String
    let details: String

    init(title: String, projectName: String, details: [String]) {
        self.title = Self.folded(title)
        self.projectName = Self.folded(projectName)
        self.details = Self.folded(details.joined(separator: "\n"))
    }

    static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }
}
