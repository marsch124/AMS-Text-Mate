import Foundation

/// "15% of 240", "15 % av 240", "240 + 25%", "240 - 15%".
public enum Percent {
    public static func answer(_ text: String) -> (shown: String, copy: String)? {
        var t = text
        for u in ["\u{2009}", "\u{00A0}", "\u{202F}"] { t = t.replacingOccurrences(of: u, with: " ") }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: "–", with: "-")
        let n = #"(\d[\d., ]*\d|\d)"#
        var result: Double?
        if let g = groups(t, #"^\#(n)\s*(?:%|percent|procent)\s+(?:of|av)\s+\#(n)$"#), let p = NumberText.parse(g[0]), let b = NumberText.parse(g[1]) {
            result = b * p / 100
        } else if let g = groups(t, #"^\#(n)\s*([+-])\s*\#(n)\s*%$"#), let b = NumberText.parse(g[0]), let p = NumberText.parse(g[2]) {
            result = g[1] == "+" ? b * (1 + p / 100) : b * (1 - p / 100)
        }
        guard let r = result, r.isFinite else { return nil }
        let s = Calc.format(r)
        return ("= " + s, s)
    }

    private static func groups(_ s: String, _ pattern: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (1..<m.numberOfRanges).map { ns.substring(with: m.range(at: $0)) }
    }
}
