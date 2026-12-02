import Foundation

public enum Paths {
    public static func looksLikePath(_ s: String) -> Bool {
        let t = clean(s)
        guard t.count > 1, !t.contains(where: { $0.isNewline }) else { return false }
        return t.hasPrefix("/") || t.hasPrefix("~/")
    }

    public static func expanded(_ s: String, home: String) -> String {
        let t = clean(s)
        if t == "~" { return home }
        if t.hasPrefix("~/") { return home + t.dropFirst() }
        return t
    }

    private static func clean(_ s: String) -> String {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        for (a, b) in [("\"", "\""), ("'", "'"), ("“", "”"), ("‘", "’")] {
            if t.count >= 2, t.hasPrefix(a), t.hasSuffix(b) { t = String(t.dropFirst().dropLast()); break }
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
