import Foundation

enum AssistantMessageSegment: Equatable {
    case paragraph(String)
    case heading(String)
    case codeBlock(String)

    static func parse(_ text: String) -> [AssistantMessageSegment] {
        var segments: [AssistantMessageSegment] = []
        var paragraphLines: [String] = []
        var codeLines: [String]?

        func flushParagraph() {
            let paragraph = paragraphLines.joined(separator: "\n").trimmingCharacters(in: .newlines)
            if !paragraph.isEmpty { segments.append(.paragraph(paragraph)) }
            paragraphLines = []
        }

        for line in text.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                if let finishedCode = codeLines {
                    segments.append(.codeBlock(finishedCode.joined(separator: "\n")))
                    codeLines = nil
                } else {
                    flushParagraph()
                    codeLines = []
                }
            } else if codeLines != nil {
                codeLines?.append(line)
            } else if let heading = headingText(trimmed) {
                flushParagraph()
                segments.append(.heading(heading))
            } else if trimmed.isEmpty {
                flushParagraph()
            } else {
                paragraphLines.append(bulletedLine(line))
            }
        }
        if let unfinishedCode = codeLines { segments.append(.codeBlock(unfinishedCode.joined(separator: "\n"))) }
        flushParagraph()
        return segments
    }

    private static func headingText(_ line: String) -> String? {
        let hashes = line.prefix { $0 == "#" }
        guard (1...6).contains(hashes.count), line.dropFirst(hashes.count).first == " " else { return nil }
        return line.dropFirst(hashes.count + 1).trimmingCharacters(in: .whitespaces)
    }

    private static func bulletedLine(_ line: String) -> String {
        let indentation = line.prefix { $0 == " " }
        let rest = line.dropFirst(indentation.count)
        guard rest.hasPrefix("- ") || rest.hasPrefix("* ") else { return line }
        return indentation + "• " + rest.dropFirst(2)
    }
}
