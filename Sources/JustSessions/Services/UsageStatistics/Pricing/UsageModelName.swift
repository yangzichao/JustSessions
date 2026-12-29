import Foundation

/// One name for a model that providers and CLIs write in several ways: `claude-haiku-4-5-20251001`, `claude-opus-5-6[1m]`,
/// `us.anthropic.claude-opus-4-5-20251101-v1:0`, `openai/gpt-6.2-sol`, and Antigravity's `Gemini 3.1 Pro (High)`.
enum UsageModelName {
    static func canonical(_ modelID: String) -> String {
        var name = modelID.lowercased().trimmingCharacters(in: .whitespaces)
        if let variant = name.firstIndex(where: { $0 == "(" || $0 == "[" }) { name = String(name[..<variant]) }
        name = name.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "-")
        if let slash = name.lastIndex(of: "/") { name = String(name[name.index(after: slash)...]) }
        if let vendor = name.range(of: "anthropic.") { name = String(name[vendor.upperBound...]) }
        name = name.replacingOccurrences(of: versionSuffix, with: "", options: .regularExpression)
        name = name.replacingOccurrences(of: dateSuffix, with: "", options: .regularExpression)
        return name.hasPrefix("claude-") ? name.replacingOccurrences(of: ".", with: "-") : name
    }

    private static let versionSuffix = #"-v\d+(:\d+)?$"#
    private static let dateSuffix = #"[-@](\d{8}|\d{4}-\d{2}-\d{2})$"#
}
