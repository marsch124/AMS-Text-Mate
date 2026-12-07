import Foundation

/// Marked lines that each hold one number: sum, average, count.
public enum LineSum {
    public static func answer(_ text: String) -> (shown: String, copy: String)? {
        let lines = text.replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        // A long column is not added up: the list must never make a marking slow.
        guard lines.count >= 2, lines.count <= 300 else { return nil }
        var values: [Double] = []
        for line in lines {
            guard let v = oneNumber(in: line) else { return nil }
            values.append(v)
        }
        let sum = values.reduce(0, +)
        let avg = (sum / Double(values.count) * 100).rounded() / 100
        guard sum.isFinite else { return nil }
        let shown = ["Sum \(Grouped.format(sum))", "Average \(Grouped.format(avg))", "\(values.count) numbers"].joined(separator: "\n")
        return (shown, Calc.format(sum))
    }

    private static let currencyWords: Set<String> = ["kr", "sek", "eur", "usd", "nok", "dkk", "gbp"]

    private static let numberRx = try! NSRegularExpression(pattern: #"\d[\d., ]*\d|\d"#)

    static func oneNumber(in raw: String) -> Double? {
        var line = raw.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
        line = line.replacingOccurrences(of: #"^\s*[-•*–·]\s+"#, with: "", options: .regularExpression)
        // dates and times are not numbers
        let dateLike = [#"\d{1,2}:\d{2}"#, #"\d{4}-\d{1,2}-\d{1,2}"#, #"\d{1,2}[./]\d{1,2}[./]\d{2,4}(?!\d)"#, #"\d{1,2}/\d{1,2}(?!\d)"#]
        for p in dateLike where line.range(of: p, options: .regularExpression) != nil { return nil }
        let re = numberRx
        let ns = line as NSString
        let matches = re.matches(in: line, range: NSRange(location: 0, length: ns.length))
        guard matches.count == 1, let m = matches.first else { return nil }
        let token = ns.substring(with: m.range)
        guard var v = NumberText.parse(token) else { return nil }
        // letters stuck to the number: only a currency word is fine
        let before = ns.substring(to: m.range.location)
        let after = ns.substring(from: m.range.location + m.range.length)
        if let c = before.last, c.isLetter || c.isNumber {
            let word = String(before.reversed().prefix { $0.isLetter }.reversed()).lowercased()
            if before.last?.isLetter == true && !currencyWords.contains(word) { return nil }
        }
        if let c = after.first, c.isLetter || c.isNumber {
            let word = String(after.prefix { $0.isLetter }).lowercased()
            if !currencyWords.contains(word) { return nil }
        }
        if before.hasSuffix("-") || before.hasSuffix("−") {
            let b = before.dropLast()
            if b.isEmpty || b.last == " " { v = -v }
        }
        return v
    }
}

/// "1 234.5": Calc.format with a space between thousands.
enum Grouped {
    static func format(_ v: Double) -> String {
        let s = Calc.format(v)
        var neg = false, body = s
        if body.hasPrefix("-") { neg = true; body.removeFirst() }
        let parts = body.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        var out = ""
        for (i, ch) in parts[0].reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append(" ") }
            out.append(ch)
        }
        var r = String(out.reversed())
        if parts.count > 1 { r += "." + parts[1] }
        return (neg ? "-" : "") + r
    }
}
