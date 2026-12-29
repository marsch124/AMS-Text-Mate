import Foundation

public struct Context {
    public var text: String
    public var editable: Bool
    public var clipboardHasText: Bool
    public var misspelled: Bool
    public var pathExists: Bool
    /// The Mac is reading a text aloud right now: the Read aloud button shows for any marking, as "Stop reading".
    public var speaking = false
    /// The clipboard holds plain text that Collect may add to: not a copied file or picture (they would turn into
    /// their name), and not something a password manager marked as secret.
    public var canCollect = false

    public init(text: String, editable: Bool, clipboardHasText: Bool, misspelled: Bool, pathExists: Bool, speaking: Bool = false) {
        self.speaking = speaking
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

        // Words with a letter in them: numbers, dates and prices are not prose to count or read aloud.
        let letterWords = words.filter { $0.contains { $0.isLetter } }.count
        // Two or more short lines are a list, not a paragraph broken by a PDF: Tidy up leaves them alone.
        let lines = text.components(separatedBy: .newlines).map { $0.split(whereSeparator: { $0.isWhitespace }).count }.filter { $0 > 0 }
        let isList = lines.count >= 2 && lines.allSatisfy { $0 <= 3 }

        func fits(_ b: ButtonID) -> Bool {
            switch b {
            case .pastePlain: return c.editable && c.clipboardHasText
            case .uppercase: return hasLetter && text.uppercased() != text
            case .lowercase: return hasLetter && text.lowercased() != text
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
            case .dateInfo: return DateInfo.answer(text) != nil
            case .addUp: return LineSum.answer(text) != nil
            case .percent: return Percent.answer(text) != nil
            case .vat: return Vat.answer(text) != nil
            case .count: return letterWords >= 5 && TextCount.answer(text) != nil
            case .tidy: return !isList && LineSum.answer(text) == nil && Tidy.clean(text) != nil
            case .map: return Address.find(text) != nil
            case .parcel: return Parcel.find(text) != nil
            case .speak: return c.speaking || letterWords >= 3
            case .newMail: return MailAddress.find(text) != nil
            case .lexicon: return Lexicon.fits(text)
            case .paragon, .calendar: return true
            // Search words, not a page of text: up to 100 letters on one line.
            case .youtube, .images: return hasLetter && Outgoing.oneLine(text).count <= 100
            case .askClaude: return hasLetter
            case .cleanLink: return CleanLink.clean(text) != nil
            // Plain text must already be copied, or there is nothing to add to.
            case .collect: return c.canCollect
            // A click swaps the word, so the text must be one that can be typed in.
            case .otherWords: return c.editable && oneWord && isPlainWord(trimmed)
            }
        }
        var seen = Set<ButtonID>()
        return enabled.filter { seen.insert($0).inserted && fits($0) }
    }

    private static func isPlainWord(_ s: String) -> Bool {
        s.contains { $0.isLetter } && s.allSatisfy { $0.isLetter || $0 == "-" || $0 == "'" || $0 == "\u{2019}" }
    }
}
