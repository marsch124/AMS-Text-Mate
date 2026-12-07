import Foundation

/// Text copied from a PDF: joins broken lines, mends split words, trims spaces.
public enum Tidy {
    public static func clean(_ text: String) -> String? {
        let input = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let hasDouble = input.range(of: #"[ \t]{2,}|\t"#, options: .regularExpression) != nil
        if !input.contains("\n") && !hasDouble { return nil }

        var out: [String] = []
        var current: String?
        func flush() { if let c = current { out.append(c); current = nil } }
        for rawLine in input.components(separatedBy: "\n") {
            let line = rawLine.replacingOccurrences(of: #"[\p{Zs}\t]+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                flush()
                if !out.isEmpty && out.last != "" { out.append("") }
                continue
            }
            guard let c = current else { current = line; continue }
            if line.range(of: #"^([-•*]|\d+[.)])\s"#, options: .regularExpression) != nil {
                flush(); current = line
            } else if c.hasSuffix("-"), c.dropLast().last?.isLetter == true, line.first?.isLowercase == true {
                current = String(c.dropLast()) + line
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
