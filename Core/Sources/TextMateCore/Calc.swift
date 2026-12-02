import Foundation

public enum Calc {
    public static func evaluate(_ s: String) -> Double? {
        var t = s
        for (a, b) in [("×", "*"), ("÷", "/"), ("−", "-"), ("–", "-"), ("\u{2009}", " "), ("\u{00A0}", " "), ("\u{202F}", " ")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        t = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        // Dates and phone numbers: digits joined by "-".
        let compact = t.filter { !$0.isWhitespace }
        if compact.range(of: #"^\d+(-\d+)+$"#, options: .regularExpression) != nil {
            let groups = compact.split(separator: "-")
            if groups.contains(where: { $0.count > 1 && $0.hasPrefix("0") }) { return nil }
            if compact.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil { return nil }
        }
        var p = Parser(chars: Array(t))
        guard let v = p.expression() else { return nil }
        p.skip()
        guard p.pos == p.chars.count, p.operators >= 1, v.isFinite else { return nil }
        return v
    }

    public static func format(_ v: Double) -> String {
        NumberText.trimmed(v, decimals: 6)
    }

    private struct Parser {
        let chars: [Character]
        var pos = 0
        var operators = 0

        init(chars: [Character]) { self.chars = chars }

        mutating func skip() { while pos < chars.count, chars[pos] == " " { pos += 1 } }
        func peek(_ o: Int = 0) -> Character? { pos + o < chars.count ? chars[pos + o] : nil }
        func isDigit(_ c: Character?) -> Bool { c.map { $0.isASCII && $0.isNumber } ?? false }

        mutating func expression() -> Double? {
            guard var v = term() else { return nil }
            while true {
                skip()
                guard let c = peek(), c == "+" || c == "-" else { return v }
                pos += 1; operators += 1
                guard let r = term() else { return nil }
                v = c == "+" ? v + r : v - r
            }
        }

        mutating func term() -> Double? {
            guard var v = unary() else { return nil }
            while true {
                skip()
                guard let c = peek(), c == "*" || c == "/" else { return v }
                pos += 1; operators += 1
                guard let r = unary() else { return nil }
                if c == "/" { if r == 0 { return nil }; v /= r } else { v *= r }
            }
        }

        mutating func unary() -> Double? {
            skip()
            if peek() == "-" { pos += 1; return unary().map { -$0 } }
            if peek() == "+" { pos += 1; return unary() }
            return power()
        }

        mutating func power() -> Double? {
            guard let base = postfix() else { return nil }
            skip()
            if peek() == "^" {
                pos += 1; operators += 1
                guard let e = unary() else { return nil }
                return pow(base, e)
            }
            return base
        }

        mutating func postfix() -> Double? {
            guard var v = primary() else { return nil }
            while true {
                skip()
                if peek() == "%" { pos += 1; v /= 100 } else { return v }
            }
        }

        mutating func primary() -> Double? {
            skip()
            if peek() == "(" {
                pos += 1
                guard let v = expression() else { return nil }
                skip()
                guard peek() == ")" else { return nil }
                pos += 1
                return v
            }
            return number()
        }

        mutating func number() -> Double? {
            guard isDigit(peek()) else { return nil }
            var whole = ""
            while true {
                while isDigit(peek()) { whole.append(chars[pos]); pos += 1 }
                // a space before exactly three digits is a thousands separator
                if peek() == " ", isDigit(peek(1)), isDigit(peek(2)), isDigit(peek(3)), !isDigit(peek(4)) {
                    pos += 1
                    continue
                }
                break
            }
            var frac = ""
            if let c = peek(), c == "." || c == ",", isDigit(peek(1)) {
                pos += 1
                while isDigit(peek()) { frac.append(chars[pos]); pos += 1 }
            }
            return Double(frac.isEmpty ? whole : whole + "." + frac)
        }
    }
}
