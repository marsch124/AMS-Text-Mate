import Foundation

public enum Money {
    public struct Amount: Equatable {
        public let value: Double
        public let code: String
    }

    private static let symbols: [String: String] = ["€": "EUR", "$": "USD", "£": "GBP", "¥": "JPY", "KR": "SEK"]
    private static let codes: Set<String> = ["SEK", "NOK", "DKK", "CHF", "GBP", "JPY", "PLN", "CAD", "AUD", "EUR", "USD"]

    public static func parse(_ s: String) -> Amount? {
        var t = s
        for u in ["\u{2009}", "\u{00A0}", "\u{202F}"] { t = t.replacingOccurrences(of: u, with: " ") }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        let number = #"[0-9][0-9 .,]*"#, cur = #"[€$£¥]|[A-Za-z]{2,3}"#
        if let g = groups(t, #"^(\#(cur))\s*(\#(number))$"#) { return make(code: g[0], number: g[1]) }
        if let g = groups(t, #"^(\#(number))\s*(\#(cur))$"#) { return make(code: g[1], number: g[0]) }
        return nil
    }

    /// "869 kr"; whole kronor from 100 up, 2 decimals (comma) below; a space between thousands.
    public static func format(sek: Double) -> String {
        if abs(sek) >= 100 {
            let digits = String(Int(sek.rounded().magnitude))
            var out = ""
            for (i, ch) in digits.reversed().enumerated() {
                if i > 0 && i % 3 == 0 { out.append(" ") }
                out.append(ch)
            }
            return (sek < 0 ? "-" : "") + String(out.reversed()) + " kr"
        }
        return String(format: "%.2f", sek).replacingOccurrences(of: ".", with: ",") + " kr"
    }

    private static func make(code raw: String, number: String) -> Amount? {
        let key = raw.uppercased()
        let code = symbols[key] ?? key
        guard codes.contains(code), let v = NumberText.parse(number) else { return nil }
        return Amount(value: v, code: code)
    }

    private static func groups(_ s: String, _ pattern: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (1..<m.numberOfRanges).compactMap { Range(m.range(at: $0), in: s).map { String(s[$0]) } }
    }
}
