import Foundation

public enum Address {
    private static let swedishEndings = ["gatan", "vägen", "gränd", "torget", "allén", "stigen", "backen", "plan", "väg", "gata"]
    private static let streetWords: Set<String> = [
        "street", "st", "road", "rd", "avenue", "ave", "lane", "square", "calle", "avenida", "plaza",
        "strasse", "straße", "platz",
    ]
    private static let numberFirst: Set<String> = ["calle", "avenida", "plaza"]

    public static func find(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 200 else { return nil }
        let lines = trimmed.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty, lines.count <= 4 else { return nil }
        let oneLine = lines.joined(separator: ", ")
        if detectorAccepts(trimmed) || ruleAccepts(lines) { return oneLine }
        return nil
    }

    public static func mapURL(_ address: String) -> URL? {
        guard let q = address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=?#/;:@$,"))) else { return nil }
        return URL(string: "https://maps.apple.com/?q=" + q)
    }

    // MARK: detector

    private static func detectorAccepts(_ s: String) -> Bool {
        guard let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.address.rawValue) else { return false }
        let ns = s as NSString
        let total = s.filter { !$0.isWhitespace }.count
        guard total > 0 else { return false }
        for m in det.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            let covered = ns.substring(with: m.range).filter { !$0.isWhitespace }.count
            let comps = m.addressComponents ?? [:]
            let hasStreetOrZip = comps[.street] != nil || comps[.zip] != nil
            if hasStreetOrZip, Double(covered) >= 0.6 * Double(total) { return true }
        }
        return false
    }

    // MARK: rule

    private static func ruleAccepts(_ lines: [String]) -> Bool {
        for (i, line) in lines.enumerated() where lineFits(line) {
            let others = lines.enumerated().filter { $0.offset != i }
            if others.allSatisfy({ tokens($0.element).count <= 4 }) { return true }
        }
        return false
    }

    private static func tokens(_ line: String) -> [String] {
        line.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    private static func isNumber(_ t: String) -> Bool {
        let c = t.trimmingCharacters(in: CharacterSet(charactersIn: ",."))
        guard (1...5).contains(c.count), let f = c.first, f.isNumber else { return false }
        let digits = c.prefix(while: { $0.isNumber })
        guard digits.count <= 4 else { return false }
        let rest = c.dropFirst(digits.count)
        return rest.isEmpty || (rest.count == 1 && rest.first!.isLetter)
    }

    private static func clean(_ t: String) -> String { t.trimmingCharacters(in: CharacterSet(charactersIn: ",.;:")) }

    private static func isSwedishStreet(_ raw: String) -> Bool {
        let t = clean(raw)
        guard let f = t.first, f.isUppercase else { return false }
        let l = t.lowercased()
        return swedishEndings.contains { l.hasSuffix($0) && l.count > $0.count }
    }

    private static func lineFits(_ line: String) -> Bool {
        let toks = tokens(line)
        guard !toks.isEmpty, toks.count <= 8 else { return false }
        for (i, raw) in toks.enumerated() {
            let w = clean(raw)
            if isSwedishStreet(w) {
                guard i == 0 || (i == 1 && isCapitalised(clean(toks[0]))) else { continue }
                if i + 1 < toks.count, isNumber(toks[i + 1]) { return true }
            } else if streetWords.contains(w.lowercased()), let f = w.first, f.isUppercase {
                let lower = w.lowercased()
                if numberFirst.contains(lower) {
                    // "Calle Mayor 5"
                    guard i == 0 else { continue }
                    for j in 1...2 where i + j < toks.count && isNumber(toks[i + j]) { return true }
                } else {
                    // "12 Baker Street", "Baker Street 12", "Hauptstrasse"-style words handled below
                    guard i >= 1, i <= 3 else { continue }
                    let before = toks[0..<i].map(clean)
                    if isNumber(toks[0]), before.dropFirst().allSatisfy(isCapitalised) { return true }
                    if before.allSatisfy(isCapitalised), i + 1 < toks.count, isNumber(toks[i + 1]) { return true }
                }
            } else {
                // "Hauptstrasse 5", "Goethestraße 3"
                let l = w.lowercased()
                if (l.hasSuffix("strasse") || l.hasSuffix("straße")), l.count > 7, w.first!.isUppercase,
                   i == 0, i + 1 < toks.count, isNumber(toks[i + 1]) { return true }
            }
        }
        return false
    }

    private static func isCapitalised(_ s: String) -> Bool { s.first?.isUppercase ?? false }
}
