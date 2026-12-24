import Foundation

enum ToolCallSummary {
    static let maximumLength = 240

    private static let descriptiveArgumentKeys = [
        "command", "cmd", "file_path", "filePath", "path", "pattern", "url", "query",
        "description", "title", "task_name", "message", "prompt",
    ]

    static func summary(toolName: String, arguments: [String: Any]) -> String {
        summary(toolName: toolName, argumentKeys: Array(arguments.keys)) { key in
            switch arguments[key] {
            case let text as String: text
            case let parts as [String]: parts.joined(separator: " ")
            default: nil
            }
        }
    }

    static func summary(toolName: String, arguments: BorrowedJSONValue?) -> String {
        summary(toolName: toolName, argumentKeys: arguments?.keys ?? []) { key in
            let argument = arguments?[key]
            return argument?.string ?? argument?.strings?.joined(separator: " ")
        }
    }

    static func summary(toolName: String, freeformInput: String) -> String {
        line(toolName: toolName, detail: freeformInput)
    }

    private static func summary(
        toolName: String, argumentKeys: @autoclosure () -> [String], argumentText: (String) -> String?
    ) -> String {
        func firstVisibleText(ofArguments keys: [String]) -> String? {
            for key in keys {
                if let text = argumentText(key), text.contains(where: { !$0.isWhitespace }) { return text }
            }
            return nil
        }
        let detail = firstVisibleText(ofArguments: descriptiveArgumentKeys) ?? firstVisibleText(ofArguments: argumentKeys().sorted())
        return line(toolName: toolName, detail: detail)
    }

    private static func line(toolName: String, detail: String?) -> String {
        guard let firstDetailLine = detail.flatMap(firstVisibleLine) else { return toolName }
        let text = "\(toolName) · \(firstDetailLine)"
        guard let end = text.index(text.startIndex, offsetBy: maximumLength, limitedBy: text.endIndex), end < text.endIndex
        else { return text }
        return text[..<end] + "…"
    }

    private static func firstVisibleLine(of text: String) -> String? {
        let scalars = text.unicodeScalars
        guard let start = scalars.firstIndex(where: { !isLineBreak($0) && !isBlank($0) }) else { return nil }
        let end = scalars[start...].firstIndex(where: isLineBreak) ?? scalars.endIndex
        return text[start..<end].trimmingCharacters(in: .whitespaces)
    }

    private static func isLineBreak(_ scalar: Unicode.Scalar) -> Bool {
        scalar.isASCII ? (0x0A...0x0D).contains(scalar.value) : CharacterSet.newlines.contains(scalar)
    }

    private static func isBlank(_ scalar: Unicode.Scalar) -> Bool {
        scalar.isASCII ? scalar == " " || scalar == "\t" : CharacterSet.whitespaces.contains(scalar)
    }
}
