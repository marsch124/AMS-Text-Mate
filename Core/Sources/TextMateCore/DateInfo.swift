import Foundation

/// A marked date by itself ("14 March 2027", "Dec 7", "2026-12-07") → its weekday, and how far away it is.
public enum DateInfo {
    /// Two lines: "Sun 14 Mar 2027" and "in 97 days · week 10". nil when the text is more than a date.
    public static func answer(_ text: String, now: Date = Date(), zone: TimeZone = .current) -> String? {
        let whole = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        guard !whole.isEmpty, whole.count <= 60 else { return nil }
        let (rest, day) = WorldClock.takeDate(whole)
        // A written date only; weekday and filler words may stand beside it ("Sunday, 14 March 2027").
        guard let day, case .ymd = day, WorldClock.cleanPlace(rest).isEmpty else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        guard let parts = WorldClock.resolve(day, now: now, cal: cal), let date = cal.date(from: parts) else { return nil }
        let k = cal.dateComponents([.weekday, .day, .month, .year], from: date)
        let first = "\(WorldClock.dayNames[((k.weekday ?? 1) + 6) % 7]) \(k.day ?? 1) \(WorldClock.monthNames[((k.month ?? 1) + 11) % 12]) \(k.year ?? 0)"
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: date).day ?? 0
        let away: String
        switch days {
        case 0: away = "today"
        case 1: away = "tomorrow"
        case -1: away = "yesterday"
        default: away = days > 0 ? "in \(days) days" : "\(-days) days ago"
        }
        var iso = Calendar(identifier: .iso8601)
        iso.timeZone = zone
        return first + "\n" + away + " · week \(iso.component(.weekOfYear, from: date))"
    }
}
