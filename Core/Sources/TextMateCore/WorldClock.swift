import Foundation

public struct ClockCity: Equatable, Sendable {
    public let name: String
    public let zone: String
    /// Other ways to write it (lower case): a short name or a zone abbreviation.
    public let aliases: [String]
}

/// "15:00", "3 pm New York" → the same moment in the user's cities.
public enum WorldClock {
    public static let cities: [ClockCity] = [
        ClockCity(name: "Stockholm", zone: "Europe/Stockholm", aliases: ["norrköping", "norrkoping", "sweden", "vienna", "wien", "berlin", "paris", "cet", "cest"]),
        ClockCity(name: "London", zone: "Europe/London", aliases: ["uk", "gmt", "bst"]),
        ClockCity(name: "Reykjavik", zone: "Atlantic/Reykjavik", aliases: []),
        ClockCity(name: "Helsinki", zone: "Europe/Helsinki", aliases: ["eet", "eest"]),
        ClockCity(name: "Dubai", zone: "Asia/Dubai", aliases: []),
        ClockCity(name: "Mumbai", zone: "Asia/Kolkata", aliases: ["delhi", "india", "ist"]),
        ClockCity(name: "Singapore", zone: "Asia/Singapore", aliases: []),
        ClockCity(name: "Hong Kong", zone: "Asia/Hong_Kong", aliases: ["hongkong"]),
        ClockCity(name: "Shanghai", zone: "Asia/Shanghai", aliases: ["beijing", "china"]),
        ClockCity(name: "Tokyo", zone: "Asia/Tokyo", aliases: ["jst", "japan"]),
        ClockCity(name: "Sydney", zone: "Australia/Sydney", aliases: ["aest", "aedt", "melbourne"]),
        ClockCity(name: "Auckland", zone: "Pacific/Auckland", aliases: ["nzst", "nzdt"]),
        ClockCity(name: "New York", zone: "America/New_York", aliases: ["nyc", "est", "edt", "et", "boston", "toronto"]),
        ClockCity(name: "Chicago", zone: "America/Chicago", aliases: ["cst", "cdt", "ct"]),
        ClockCity(name: "Denver", zone: "America/Denver", aliases: ["mst", "mdt", "mt"]),
        ClockCity(name: "Los Angeles", zone: "America/Los_Angeles", aliases: ["la", "pst", "pdt", "pt", "san francisco", "sf", "seattle"]),
        ClockCity(name: "São Paulo", zone: "America/Sao_Paulo", aliases: ["sao paulo", "brazil"]),
    ]
    /// Shown when nothing else is chosen.
    public static let defaultShown = ["Stockholm"]

    struct Parsed { var hour: Int?; var minute: Int; var zone: TimeZone? }

    static func zone(named raw: String) -> TimeZone? {
        let n = raw.lowercased().trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ",.")))
        if n == "utc" || n == "z" { return TimeZone(identifier: "UTC") }
        for c in cities where c.name.lowercased() == n || c.aliases.contains(n) { return TimeZone(identifier: c.zone) }
        return nil
    }

    /// nil when the text is not a time and/or a known place.
    static func parse(_ text: String) -> Parsed? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.count <= 40, !t.contains("\n") else { return nil }
        // time: 15:00 · 15.30 · 3 pm · 3:30pm · kl 15:00
        let pattern = #"(?i)(?:\bkl\.?\s*)?\b(\d{1,2})(?:[.:](\d{2}))?\s*(a\.?m\.?|p\.?m\.?)?(?![\d:])"#
        let re = try! NSRegularExpression(pattern: pattern)
        let ns = t as NSString
        for m in re.matches(in: t, range: NSRange(location: 0, length: ns.length)) {
            let hourS = ns.substring(with: m.range(at: 1))
            let hasMin = m.range(at: 2).location != NSNotFound
            let ampm = m.range(at: 3).location != NSNotFound ? ns.substring(with: m.range(at: 3)).lowercased() : nil
            // A bare number ("15") is not a time: it needs minutes or am/pm.
            guard hasMin || ampm != nil, var h = Int(hourS) else { continue }
            let minute = hasMin ? Int(ns.substring(with: m.range(at: 2))) ?? 0 : 0
            guard minute < 60 else { continue }
            if let ampm {
                guard (1...12).contains(h) else { continue }
                let pm = ampm.hasPrefix("p")
                h = h % 12 + (pm ? 12 : 0)
            } else { guard h < 24 else { continue } }
            let rest = ns.replacingCharacters(in: m.range, with: "").trimmingCharacters(in: .whitespaces)
            if rest.isEmpty { return Parsed(hour: h, minute: minute, zone: nil) }
            guard let z = zone(named: rest) else { return nil }
            return Parsed(hour: h, minute: minute, zone: z)
        }
        // only a place: the time now there
        if let z = zone(named: t) { return Parsed(hour: nil, minute: 0, zone: z) }
        return nil
    }

    public static func fits(_ text: String) -> Bool { parse(text) != nil }

    /// One line per chosen city: "09:00 New York" (+1d / −1d when the day differs from the source's day).
    public static func convert(_ text: String, now: Date = Date(), local: TimeZone = .current, show: [String]) -> String? {
        guard let p = parse(text) else { return nil }
        let source = p.zone ?? local
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = source
        var moment = now
        if let h = p.hour {
            var d = cal.dateComponents([.year, .month, .day], from: now)
            d.hour = h; d.minute = p.minute
            guard let at = cal.date(from: d) else { return nil }
            moment = at
        }
        let sourceDay = cal.startOfDay(for: moment)
        var lines: [String] = []
        for name in show {
            guard let c = cities.first(where: { $0.name == name }), let tz = TimeZone(identifier: c.zone) else { continue }
            if tz.identifier == source.identifier && p.zone != nil { continue }   // the place that was marked
            var cc = Calendar(identifier: .gregorian); cc.timeZone = tz
            let comps = cc.dateComponents([.year, .month, .day, .hour, .minute], from: moment)
            let dayDiff = cc.dateComponents([.day], from: sourceDay.dayOnly(in: source, as: tz, cal: cal), to: cc.startOfDay(for: moment)).day ?? 0
            var line = String(format: "%02d:%02d %@", comps.hour ?? 0, comps.minute ?? 0, c.name)
            if dayDiff > 0 { line += " +\(dayDiff)d" } else if dayDiff < 0 { line += " −\(-dayDiff)d" }
            lines.append(line)
        }
        guard !lines.isEmpty else { return nil }
        if let z = p.zone, p.hour != nil {
            let c = cities.first { TimeZone(identifier: $0.zone)?.identifier == z.identifier }
            let head = String(format: "%02d:%02d %@", p.hour ?? 0, p.minute, c?.name ?? z.abbreviation() ?? "UTC")
            lines.insert(head, at: 0)
        }
        return lines.joined(separator: "\n")
    }
}

private extension Date {
    /// The calendar day of `self` in `source`, as the start of the same y/m/d in `tz` (so day differences compare dates, not hours).
    func dayOnly(in source: TimeZone, as tz: TimeZone, cal: Calendar) -> Date {
        var c = cal
        c.timeZone = source
        let d = c.dateComponents([.year, .month, .day], from: self)
        var t = Calendar(identifier: .gregorian)
        t.timeZone = tz
        return t.date(from: d) ?? self
    }
}
