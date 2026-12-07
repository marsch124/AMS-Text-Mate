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

    /// The day written beside the time: "December 7", "2026-12-07", "tomorrow", "Tuesday".
    enum DayRef: Equatable {
        case ymd(year: Int?, month: Int, day: Int)
        /// Days from today: today 0, tomorrow 1.
        case offset(Int)
        /// 1 = Sunday … 7 = Saturday: the next such day, today counts.
        case weekday(Int)
    }

    struct Parsed { var hour: Int?; var minute: Int; var zone: TimeZone?; var day: DayRef? = nil }

    /// Month names and short forms, English and Swedish (lower case) → 1…12.
    static let months: [String: Int] = [
        "january": 1, "januari": 1, "jan": 1, "february": 2, "februari": 2, "feb": 2, "march": 3, "mars": 3, "mar": 3,
        "april": 4, "apr": 4, "may": 5, "maj": 5, "june": 6, "juni": 6, "jun": 6, "july": 7, "juli": 7, "jul": 7,
        "august": 8, "augusti": 8, "aug": 8, "september": 9, "sept": 9, "sep": 9, "october": 10, "oktober": 10, "oct": 10, "okt": 10,
        "november": 11, "nov": 11, "december": 12, "dec": 12,
    ]
    static let weekdays: [String: Int] = [
        "sunday": 1, "söndag": 1, "monday": 2, "måndag": 2, "tuesday": 3, "tisdag": 3, "wednesday": 4, "onsdag": 4,
        "thursday": 5, "torsdag": 5, "friday": 6, "fredag": 6, "saturday": 7, "lördag": 7,
        "sun": 1, "sön": 1, "mon": 2, "mån": 2, "tue": 3, "tues": 3, "tis": 3, "wed": 4, "ons": 4,
        "thu": 5, "thur": 5, "thurs": 5, "tors": 5, "fri": 6, "fre": 6, "sat": 7, "lör": 7,
    ]
    static let dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    static let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    private static let monthAlt = months.keys.sorted { $0.count > $1.count }.joined(separator: "|")
    private static func rx(_ pattern: String) -> NSRegularExpression { try! NSRegularExpression(pattern: "(?i)" + pattern) }
    /// 2026-12-07
    private static let isoDate = rx(#"(?<![\d-])(\d{4})-(\d{2})-(\d{2})(?![\d-])"#)
    /// December 7 · Dec. 7th, 2026 — not "May 6 pm" or "May 6:30"
    private static let monthDay = rx(#"\b("# + monthAlt + #")\.?\s+(\d{1,2})(?:st|nd|rd|th)?(?!\s*(?:[ap]\.?m\b|[:.]\d)|\d)(?:,?\s+(\d{4})(?!\d))?"#)
    /// 7 December · 7th Dec 2026 · 7 december — not the minutes of "18:12 May"
    private static let dayMonth = rx(#"(?<![:.\d])(\d{1,2})(?:st|nd|rd|th)?\.?\s+("# + monthAlt + #")\b\.?(?:,?\s+(\d{4})(?!\d))?"#)
    private static let dayWord = rx(#"\b(today|tonight|idag|ikväll|tomorrow|imorgon|i morgon)\b"#)
    private static let weekdayWord = rx("\\b(" + weekdays.keys.sorted { $0.count > $1.count }.joined(separator: "|") + ")\\b")
    private static let timeRx = rx(#"(?:\b(?:klockan|kl\.?)\s*)?\b(\d{1,2})(?:[.:](\d{2}))?\s*(a\.?m\.?|p\.?m\.?)?(?![\d:])"#)

    /// Finds a written date and takes it out of the text, so its numbers are not read as the time.
    /// A weekday alone counts as a day too, but stays in the text (it is a filler word there).
    static func takeDate(_ t: String) -> (rest: String, day: DayRef?) {
        let ns = t as NSString
        let all = NSRange(location: 0, length: ns.length)
        func first(_ re: NSRegularExpression) -> NSTextCheckingResult? { re.firstMatch(in: t, range: all) }
        func str(_ m: NSTextCheckingResult, _ i: Int) -> String? {
            m.range(at: i).location == NSNotFound ? nil : ns.substring(with: m.range(at: i)).lowercased()
        }
        func cut(_ m: NSTextCheckingResult) -> String { ns.replacingCharacters(in: m.range, with: " ") }
        if let m = first(isoDate), let y = Int(str(m, 1) ?? ""), let mo = Int(str(m, 2) ?? ""), let d = Int(str(m, 3) ?? "") {
            return (cut(m), .ymd(year: y, month: mo, day: d))
        }
        if let m = first(monthDay), let mo = months[str(m, 1) ?? ""], let d = Int(str(m, 2) ?? "") {
            return (cut(m), .ymd(year: Int(str(m, 3) ?? ""), month: mo, day: d))
        }
        if let m = first(dayMonth), let d = Int(str(m, 1) ?? ""), let mo = months[str(m, 2) ?? ""] {
            return (cut(m), .ymd(year: Int(str(m, 3) ?? ""), month: mo, day: d))
        }
        if let m = first(dayWord), let w = str(m, 1) {
            return (cut(m), .offset(["tomorrow", "imorgon", "i morgon"].contains(w) ? 1 : 0))
        }
        if let m = first(weekdayWord), let n = weekdays[str(m, 1) ?? ""] {
            return (t, .weekday(n))
        }
        return (t, nil)
    }

    /// Zone words that only count next to a time ("6 p.m. Pacific"); alone they are ordinary words.
    static let timeWords: [String: String] = [
        "pacific": "America/Los_Angeles", "us pacific": "America/Los_Angeles", "west coast": "America/Los_Angeles",
        "eastern": "America/New_York", "us eastern": "America/New_York", "east coast": "America/New_York",
        "central": "America/Chicago", "us central": "America/Chicago",
        "mountain": "America/Denver", "us mountain": "America/Denver",
        "central european": "Europe/Stockholm", "swedish": "Europe/Stockholm", "svensk": "Europe/Stockholm",
        "eastern european": "Europe/Helsinki",
        "british": "Europe/London", "greenwich mean": "Europe/London",
    ]

    /// Words around a time or place that say nothing about the zone: "at 6 pm", "Tuesday 6 p.m. Pacific", "klockan 18:00".
    static let fillers: Set<String> = [
        "at", "in", "on", "kl", "klockan", "today", "tomorrow", "tonight", "idag", "imorgon", "ikväll",
        "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
        "måndag", "tisdag", "onsdag", "torsdag", "fredag", "lördag", "söndag",
        "mon", "tue", "tues", "wed", "thu", "thur", "thurs", "fri", "sat", "sun", "mån", "tis", "ons", "tors", "fre", "lör", "sön",
    ]
    /// Endings after a zone word that add nothing: "Pacific Time", "Eastern Standard Time", "svensk tid", "Pacific Standard".
    static let tails: [[String]] = [["standard", "time"], ["daylight", "time"], ["summer", "time"], ["local", "time"], ["time"], ["tid"], ["standard"], ["daylight"]]

    /// The place as written, without brackets, filler words at either end and an added "time" / "standard time" / "tid".
    /// `dropFillers` only next to a time: "in Berlin" marked alone is ordinary text, not a place.
    static func cleanPlace(_ raw: String, dropFillers: Bool = true) -> String {
        var n = raw.lowercased()
        for ch in ["(", ")", "[", "]"] { n = n.replacingOccurrences(of: ch, with: " ") }
        let edge = CharacterSet(charactersIn: ",.;:–—-")
        var words = n.split(whereSeparator: { $0.isWhitespace }).map { $0.trimmingCharacters(in: edge) }.filter { !$0.isEmpty }
        guard dropFillers else { return words.joined(separator: " ") }
        while let f = words.first, fillers.contains(f) { words.removeFirst() }
        while let l = words.last, fillers.contains(l) { words.removeLast() }
        for tail in tails where words.count >= tail.count && Array(words.suffix(tail.count)) == tail {
            words.removeLast(tail.count); break
        }
        return words.joined(separator: " ")
    }

    /// The text without what stands in round brackets, and what stood in them: "Pacific Time (PT)" → "Pacific Time", "PT".
    static func splitBrackets(_ raw: String) -> (outside: String, inside: String) {
        var outside = "", inside = "", depth = 0
        for ch in raw {
            if ch == "(" { depth += 1; outside.append(" "); inside.append(" ") }
            else if ch == ")" { depth = max(0, depth - 1) }
            else if depth > 0 { inside.append(ch) } else { outside.append(ch) }
        }
        return (outside, inside)
    }

    static func zone(named raw: String, withTime: Bool = false) -> TimeZone? {
        let n = cleanPlace(raw, dropFillers: withTime)
        if n == "utc" || n == "z" { return TimeZone(identifier: "UTC") }
        for c in cities where c.name.lowercased() == n || c.aliases.contains(n) { return TimeZone(identifier: c.zone) }
        if withTime, let id = timeWords[n] { return TimeZone(identifier: id) }
        return nil
    }

    /// nil when the text is not a time and/or a known place.
    static func parse(_ text: String) -> Parsed? {
        // A marking that runs over a line break ("6 p.m." / "Pacific") is one piece: every run of spaces or breaks is one space.
        let whole = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        guard !whole.isEmpty, whole.count <= 80 else { return nil }
        // "December 7, 6 p.m. Pacific": the date is taken out first and kept for the answer.
        let (t, day) = takeDate(whole)
        // time: 15:00 · 15.30 · 3 pm · 3:30pm · kl 15:00
        let re = timeRx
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
            // "6 p.m. Pacific Time (PT)": the words outside the brackets decide; the brackets only when nothing else is there.
            let parts = splitBrackets(ns.replacingCharacters(in: m.range, with: " "))
            let rest = cleanPlace(parts.outside).isEmpty ? cleanPlace(parts.inside) : cleanPlace(parts.outside)
            if rest.isEmpty {
                // Only filler words beside it ("on 12.50", "Today 2.50"): a number with a dot is then a price, not a time.
                let onlyTime = (parts.outside + parts.inside).allSatisfy { $0.isWhitespace || ",.;:–—-".contains($0) }
                let dotted = hasMin && ampm == nil && ns.substring(with: NSRange(location: NSMaxRange(m.range(at: 1)), length: 1)) == "."
                // A day word counts as such a filler ("Today 2.50"); a written date does not ("7 december 18.30").
                var looseDay = false
                if let day, case .ymd = day {} else { looseDay = day != nil }
                if (!onlyTime || looseDay) && dotted { return nil }
                return Parsed(hour: h, minute: minute, zone: nil, day: day)
            }
            guard let z = zone(named: rest, withTime: true) else { return nil }
            return Parsed(hour: h, minute: minute, zone: z, day: day)
        }
        // only a place: the time now there
        if let z = zone(named: whole) { return Parsed(hour: nil, minute: 0, zone: z) }
        return nil
    }

    public static func fits(_ text: String) -> Bool { parse(text) != nil }

    /// The written day as year, month, day in the marked place. nil when there is no such day (30 February).
    static func resolve(_ day: DayRef, now: Date, cal: Calendar) -> DateComponents? {
        let today = cal.startOfDay(for: now)
        func parts(_ d: Date) -> DateComponents { cal.dateComponents([.year, .month, .day], from: d) }
        switch day {
        case .offset(let n):
            return cal.date(byAdding: .day, value: n, to: today).map(parts)
        case .weekday(let w):
            let ahead = (w - cal.component(.weekday, from: today) + 7) % 7
            return cal.date(byAdding: .day, value: ahead, to: today).map(parts)
        case .ymd(let year, let month, let d):
            func real(_ y: Int) -> Date? {
                guard let at = cal.date(from: DateComponents(year: y, month: month, day: d)) else { return nil }
                let back = parts(at)
                return back.month == month && back.day == d ? at : nil
            }
            if let year { return real(year).map(parts) }
            // No year written: the first such day that lies no more than 90 days back
            // ("December 29" read in January is last month's; "June 30" read in January is the coming one).
            let this = cal.component(.year, from: today)
            // Calendar days, not seconds (a clock change in between must not shift it); further years only for 29 February.
            for y in (this - 1)...(this + 4) {
                if let at = real(y), (cal.dateComponents([.day], from: at, to: today).day ?? 0) <= 90 { return parts(at) }
            }
            return nil
        }
    }

    /// One line per chosen city: "09:00 New York" (+1d / −1d when the day differs from the source's day).
    /// With a written date every line carries its own day instead: "Mon 7 Dec 18:00 Los Angeles";
    /// `shortDay` leaves only the weekday ("Mon 18:00 Los Angeles"), so a line fits the list's width.
    public static func convert(_ text: String, now: Date = Date(), local: TimeZone = .current, show: [String], shortDay: Bool = false) -> String? {
        guard let p = parse(text) else { return nil }
        let source = p.zone ?? local
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = source
        var moment = now
        if let h = p.hour {
            var d = cal.dateComponents([.year, .month, .day], from: now)
            if let day = p.day {
                guard let written = resolve(day, now: now, cal: cal) else { return nil }
                d = written
            }
            d.hour = h; d.minute = p.minute
            guard let at = cal.date(from: d) else { return nil }
            moment = at
        }
        let dated = p.day != nil && p.hour != nil
        func stamp(_ tz: TimeZone) -> String {
            var c = Calendar(identifier: .gregorian); c.timeZone = tz
            let k = c.dateComponents([.weekday, .day, .month], from: moment)
            let name = dayNames[((k.weekday ?? 1) + 6) % 7]
            return shortDay ? name + " " : "\(name) \(k.day ?? 1) \(monthNames[((k.month ?? 1) + 11) % 12]) "
        }
        let sourceDay = cal.startOfDay(for: moment)
        var lines: [String] = []
        for name in show {
            guard let c = cities.first(where: { $0.name == name }), let tz = TimeZone(identifier: c.zone) else { continue }
            if tz.identifier == source.identifier && p.zone != nil { continue }   // the place that was marked
            var cc = Calendar(identifier: .gregorian); cc.timeZone = tz
            let comps = cc.dateComponents([.year, .month, .day, .hour, .minute], from: moment)
            var line = String(format: "%02d:%02d %@", comps.hour ?? 0, comps.minute ?? 0, c.name)
            if dated { line = stamp(tz) + line } else {
                let dayDiff = cc.dateComponents([.day], from: sourceDay.dayOnly(in: source, as: tz, cal: cal), to: cc.startOfDay(for: moment)).day ?? 0
                if dayDiff > 0 { line += " +\(dayDiff)d" } else if dayDiff < 0 { line += " −\(-dayDiff)d" }
            }
            lines.append(line)
        }
        guard !lines.isEmpty else { return nil }
        if let z = p.zone, p.hour != nil {
            let c = cities.first { TimeZone(identifier: $0.zone)?.identifier == z.identifier }
            let head = String(format: "%02d:%02d %@", p.hour ?? 0, p.minute, c?.name ?? z.abbreviation() ?? "UTC")
            lines.insert((dated ? stamp(z) : "") + head, at: 0)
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
