import Foundation

/// An amount in Swedish kronor: the value without and with 25 % VAT.
public enum Vat {
    public static func answer(_ text: String) -> (shown: String, copy: String)? {
        var t = text
        for u in ["\u{2009}", "\u{00A0}", "\u{202F}"] { t = t.replacingOccurrences(of: u, with: " ") }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        let n = #"(\d[\d., ]*\d|\d)"#
        let raw = first(t, #"^\#(n)\s*(?:kr\.?|sek|kronor|:-)$"#) ?? first(t, #"^sek\s*\#(n)$"#)
        guard let raw, let a = NumberText.parse(raw), a.isFinite else { return nil }
        let excl = (a / 1.25 * 100).rounded() / 100
        let incl = (a * 1.25 * 100).rounded() / 100
        let shown = "excl. VAT \(Grouped.format(excl)) kr\nincl. VAT \(Grouped.format(incl)) kr"
        return (shown, shown)
    }

    private static func first(_ s: String, _ pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return ns.substring(with: m.range(at: 1))
    }
}
