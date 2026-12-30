import Testing

@testable import JustSessions

struct SheetLanguageContractTests {
    /// SwiftUI gives a sheet the system's language, not the locale its presenter chose.
    @Test func everySheetIsGivenTheAppLanguage() throws {
        let files = try ViewSourceLines().files
        let sourcesByName = Dictionary(
            uniqueKeysWithValues: files.map { ($0.path.split(separator: "/").last!, $0.lines.joined(separator: "\n")) })
        var presentationCount = 0
        for (path, lines) in files {
            for (index, line) in lines.enumerated() where line.contains(/^\s*\.sheet\(/) {
                presentationCount += 1
                let presentation = Self.block(startingAt: index, in: lines)
                let presentedSheets = presentation.matches(of: /\b([A-Z]\w*Sheet)\(/).map(\.output.1)
                let isGivenTheLanguage =
                    presentation.contains(".appLanguage(from:")
                    || !presentedSheets.isEmpty
                        && presentedSheets.allSatisfy { sourcesByName["\($0).swift"]?.contains(".appLanguage(from:") == true }
                #expect(isGivenTheLanguage, "Views/\(path):\(index + 1)")
            }
        }
        #expect(presentationCount >= 11)
    }

    private static func block(startingAt firstLine: Int, in lines: [Substring]) -> String {
        let indentation = lines[firstLine].prefix { $0 == " " }
        let end = lines[(firstLine + 1)...].firstIndex { $0.hasPrefix(indentation + "}") } ?? firstLine
        return lines[firstLine...(lines[firstLine].hasSuffix("}") ? firstLine : end)].joined(separator: "\n")
    }
}
