import Foundation

struct JumpPaletteQuery {
    private enum MatchPlace: Int {
        case wholeTitle
        case titleStart
        case titleWordStart
        case title
        case projectName
        case details
    }

    private let words: [String]

    init(_ typedText: String) {
        words = JumpPaletteSearchableText.folded(typedText).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    var isEmpty: Bool { words.isEmpty }

    /// Lower is better; nil unless every word is found.
    func rank(of text: JumpPaletteSearchableText) -> Int? {
        var rank = 0
        for word in words {
            guard let place = place(of: word, in: text) else { return nil }
            rank += place.rawValue
        }
        return rank
    }

    private func place(of word: String, in text: JumpPaletteSearchableText) -> MatchPlace? {
        if let range = text.title.range(of: word, options: .literal) {
            if range.lowerBound == text.title.startIndex { return range.upperBound == text.title.endIndex ? .wholeTitle : .titleStart }
            return text.title.hasWordStart(matching: word, from: range.lowerBound) ? .titleWordStart : .title
        }
        if text.projectName.range(of: word, options: .literal) != nil { return .projectName }
        if text.details.range(of: word, options: .literal) != nil { return .details }
        return nil
    }
}

extension String {
    fileprivate func hasWordStart(matching word: String, from firstMatch: Index) -> Bool {
        var searchStart = firstMatch
        while let match = range(of: word, options: .literal, range: searchStart..<endIndex) {
            guard match.lowerBound > startIndex else { return true }
            let previous = self[index(before: match.lowerBound)]
            if !previous.isLetter && !previous.isNumber { return true }
            searchStart = index(after: match.lowerBound)
        }
        return false
    }
}
