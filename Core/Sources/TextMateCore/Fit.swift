import Foundation

public struct Context {
    public var text: String
    public var editable: Bool
    public var clipboardHasText: Bool
    public var misspelled: Bool
    public var pathExists: Bool

    public init(text: String, editable: Bool, clipboardHasText: Bool, misspelled: Bool, pathExists: Bool) {
        self.text = text
        self.editable = editable
        self.clipboardHasText = clipboardHasText
        self.misspelled = misspelled
        self.pathExists = pathExists
    }
}

public enum Fit {
    /// Which buttons show for this marked text, in the order of `enabled` (the user's order), limited to it.
    public static func buttons(for c: Context, enabled: [ButtonID] = ButtonID.allCases) -> [ButtonID] {
        let text = c.text
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return [] }

        let hasLetter = text.contains { $0.isLetter }
        let words = trimmed.split(whereSeparator: { $0.isWhitespace })
        let oneWord = words.count == 1
        let nonEmptyLines = text.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count

        func fits(_ b: ButtonID) -> Bool {
            switch b {
            case .pastePlain: return c.editable && c.clipboardHasText
            case .uppercase: return c.editable && hasLetter && text.uppercased() != text
            case .lowercase: return c.editable && hasLetter && text.lowercased() != text
            case .sortLines: return c.editable && nonEmptyLines >= 2
            case .spelling: return c.editable && oneWord && c.misspelled
            case .search: return true
            case .openLink: return !Links.find(in: text).isEmpty
            case .translate: return hasLetter
            case .dictionary: return oneWord && isPlainWord(trimmed)
            case .revealInFinder: return Paths.looksLikePath(text) && c.pathExists
            case .calculate: return Calc.evaluate(text) != nil
            case .convert: return Units.convert(text) != nil
            case .currency:
                if let m = Money.parse(text) { return m.code != "SEK" }
                return false
            case .worldClock: return WorldClock.fits(text)
            case .paragon, .calendar: return true
            }
        }
        var seen = Set<ButtonID>()
        return enabled.filter { seen.insert($0).inserted && fits($0) }
    }

    private static func isPlainWord(_ s: String) -> Bool {
        s.contains { $0.isLetter } && s.allSatisfy { $0.isLetter || $0 == "-" || $0 == "'" || $0 == "\u{2019}" }
    }
}
