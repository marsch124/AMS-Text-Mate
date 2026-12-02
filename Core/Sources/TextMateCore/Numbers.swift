import Foundation

/// Shared number reading and writing (internal helpers).
enum NumberText {
    /// Reads "1 200,50", "1,299.00", "1.299,00", "12.50", "79". Digits, spaces, dots and commas only.
    static func parse(_ raw: String) -> Double? {
        var t = raw.trimmingCharacters(in: .whitespaces)
        if t.contains(" ") {
            guard t.range(of: #"^\d{1,3}( \d{3})+([.,]\d+)?$"#, options: .regularExpression) != nil else { return nil }
            t = t.replacingOccurrences(of: " ", with: "")
        }
        guard t.range(of: #"^\d([\d.,]*\d)?$"#, options: .regularExpression) != nil else { return nil }
        let commas = t.filter { $0 == "," }.count
        let dots = t.filter { $0 == "." }.count
        if commas > 0 && dots > 0 {
            let lastComma = t.lastIndex(of: ",")!, lastDot = t.lastIndex(of: ".")!
            let decimal: Character = lastComma > lastDot ? "," : "."
            let thousands: Character = decimal == "," ? "." : ","
            guard t.filter({ $0 == decimal }).count == 1 else { return nil }
            let parts = t.split(separator: decimal, omittingEmptySubsequences: false)
            guard parts[0].range(of: "^\\d{1,3}(\\\(thousands)\\d{3})+$", options: .regularExpression) != nil else { return nil }
            return Double(parts[0].replacingOccurrences(of: String(thousands), with: "") + "." + parts[1])
        }
        if commas + dots == 0 { return Double(t) }
        let sep: Character = commas > 0 ? "," : "."
        let parts = t.split(separator: sep, omittingEmptySubsequences: false)
        if parts.count > 2 {
            guard parts.dropFirst().allSatisfy({ $0.count == 3 }), parts[0].count <= 3 else { return nil }
            return Double(parts.joined())
        }
        if parts[1].count == 3 && parts[0].count <= 3 && parts[0] != "0" { return Double(parts.joined()) }
        return Double(parts[0] + "." + parts[1])
    }

    /// At most `max` decimals, no trailing zeros, "." as the mark.
    static func trimmed(_ v: Double, decimals max: Int) -> String {
        var s = String(format: "%.\(max)f", v)
        if s.contains(".") {
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s.removeLast() }
        }
        return (s == "-0" || s.isEmpty) ? "0" : s
    }
}
