import Foundation

/// Text copied from a PDF: joins broken lines, mends split words, trims spaces.
public enum Tidy {
    /// nil when there is nothing to tidy, or when the text is not prose (tabs, indented lines: code and tables stay as they are).
    /// `isWord` says whether a word is a real one (the app asks the Mac's spelling check): a word split with a hyphen at a
    /// line end loses the hyphen only when the joined word is real ("exam-/ple" → "example"); otherwise the hyphen stays
    /// ("well-/known" → "well-known"). Nothing is ever taken away but line breaks, plain double spaces and such a hyphen.
    public static func clean(_ text: String, isWord: (String) -> Bool = { _ in false }) -> String? {
        let input = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        guard input.count <= 20_000, !input.contains("\t") else { return nil }
        let rawLines = input.components(separatedBy: "\n")
        let space = CharacterSet(charactersIn: " ")
        if rawLines.count > 1, rawLines.contains(where: { $0.hasPrefix("  ") && !$0.trimmingCharacters(in: space).isEmpty }) { return nil }
        if rawLines.count == 1 && !input.contains("  ") { return nil }

        var out: [String] = []
        var current: String?
        func flush() { if let c = current { out.append(c); current = nil } }
        for rawLine in rawLines {
            // Plain spaces only: a hard space ("5\u{00A0}000 kr") is there on purpose.
            let line = rawLine.replacingOccurrences(of: " {2,}", with: " ", options: .regularExpression).trimmingCharacters(in: space)
            if line.isEmpty {
                flush()
                if !out.isEmpty && out.last != "" { out.append("") }
                continue
            }
            guard let c = current else { current = line; continue }
            if line.range(of: #"^([-•*]|\d+[.)])\s"#, options: .regularExpression) != nil {
                flush(); current = line
            } else if c.hasSuffix("-"), c.dropLast().last?.isLetter == true, line.first?.isLowercase == true {
                let head = String(c.dropLast().reversed().prefix { $0.isLetter }.reversed())
                let tail = String(line.prefix { $0.isLetter })
                current = isWord(head + tail) ? String(c.dropLast()) + line : c + line
            } else {
                current = c + " " + line
            }
        }
        flush()
        while out.last == "" { out.removeLast() }
        let result = out.joined(separator: "\n")
        return result == input ? nil : result
    }
}
