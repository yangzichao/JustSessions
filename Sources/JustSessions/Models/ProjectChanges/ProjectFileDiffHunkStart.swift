struct ProjectFileDiffHunkStart {
    let oldLine: Int
    let newLine: Int

    init?(header: String) {
        var rest = Substring(header).utf8[...]
        guard Self.drop("@@ -", from: &rest), let oldLine = Self.dropNumber(from: &rest) else { return nil }
        if Self.drop(",", from: &rest), Self.dropDigits(from: &rest) == nil { return nil }
        guard Self.drop(" +", from: &rest), let newLine = Self.dropNumber(from: &rest) else { return nil }
        self.oldLine = oldLine
        self.newLine = newLine
    }

    private static func drop(_ prefix: String, from text: inout Substring.UTF8View) -> Bool {
        guard text.starts(with: prefix.utf8) else { return false }
        text = text.dropFirst(prefix.utf8.count)
        return true
    }

    private static func dropDigits(from text: inout Substring.UTF8View) -> Substring.UTF8View? {
        let digits = text.prefix { (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0) }
        guard !digits.isEmpty else { return nil }
        text = text.dropFirst(digits.count)
        return digits
    }

    private static func dropNumber(from text: inout Substring.UTF8View) -> Int? {
        dropDigits(from: &text).flatMap { Int(Substring($0)) }
    }
}
