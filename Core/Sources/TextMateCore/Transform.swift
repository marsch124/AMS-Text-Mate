import Foundation

public enum Transform {
    public static func uppercase(_ s: String) -> String { s.uppercased() }
    public static func lowercase(_ s: String) -> String { s.lowercased() }

    /// Sorts lines (case-insensitive, numbers by value). Keeps the line-ending style and a trailing newline.
    public static func sortLines(_ s: String) -> String {
        let eol = s.contains("\r\n") ? "\r\n" : (s.contains("\n") ? "\n" : (s.contains("\r") ? "\r" : "\n"))
        let trailing = s.hasSuffix(eol)
        var lines = s.components(separatedBy: eol)
        if trailing { lines.removeLast() }
        let sorted = lines.enumerated().sorted { a, b in
            let r = a.element.localizedStandardCompare(b.element)
            return r == .orderedSame ? a.offset < b.offset : r == .orderedAscending
        }.map { $0.element }
        return sorted.joined(separator: eol) + (trailing ? eol : "")
    }
}
