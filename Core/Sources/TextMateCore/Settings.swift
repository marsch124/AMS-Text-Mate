import Foundation

/// An app where the list never appears by itself.
public struct AwayApp: Codable, Equatable, Identifiable, Sendable {
    /// The app's bundle identifier.
    public var id: String
    public var name: String
    public init(id: String, name: String) { self.id = id; self.name = name }
}

/// Everything the user can set. Reading is tolerant: a missing or unknown part falls back to the fresh value.
public struct TextMateSettings: Codable, Equatable, Sendable {
    /// The list appears by itself after marking text with the mouse.
    public var barOn: Bool
    /// Every button once, in the user's order.
    public var order: [ButtonID]
    /// Buttons that are switched off.
    public var off: [ButtonID]
    public var stayAway: [AwayApp]
    public var openAtLogin: Bool
    /// The order of the buttons is locked: no dragging in Settings › Buttons until it is unlocked. On by default.
    public var orderLocked: Bool = true
    /// The cities the time zone button shows (names from `WorldClock.cities`).
    public var clockCities: [String] = WorldClock.defaultShown

    public static let freshAway: [AwayApp] = [
        AwayApp(id: "com.p5sys.jump.mac.viewer", name: "Jump Desktop"),
        AwayApp(id: "com.autodesk.fusion360", name: "Autodesk Fusion"),
        AwayApp(id: "com.apple.FinalCut", name: "Final Cut Pro"),
        AwayApp(id: "com.apple.motionapp", name: "Motion"),
    ]
    /// The first order: the buttons used most get the numbers 1–9 (UPPER 1 … Calendar 7, Paste plain 8, Spelling 9).
    public static let freshOrder: [ButtonID] = [
        .uppercase, .lowercase, .search, .translate, .dictionary, .paragon, .calendar, .pastePlain, .spelling,
        .sortLines, .openLink, .revealInFinder, .calculate, .convert, .currency, .worldClock,
        .dateInfo, .addUp, .percent, .vat, .count, .tidy, .map, .parcel, .speak, .newMail, .lexicon,
        .youtube, .images, .askClaude, .cleanLink, .collect, .otherWords,
    ]
    public static let fresh = TextMateSettings(barOn: true, order: freshOrder, off: [], stayAway: freshAway, openAtLogin: true)

    public init(barOn: Bool, order: [ButtonID], off: [ButtonID], stayAway: [AwayApp], openAtLogin: Bool) {
        self.barOn = barOn; self.order = order; self.off = off; self.stayAway = stayAway; self.openAtLogin = openAtLogin
        normalise()
    }

    enum CodingKeys: String, CodingKey { case barOn, order, off, stayAway, openAtLogin, orderLocked, clockCities }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let f = Self.fresh
        barOn = (try? c.decodeIfPresent(Bool.self, forKey: .barOn)) ?? f.barOn
        // Unknown button names (from a newer version) are dropped, never an error.
        let names = (try? c.decodeIfPresent([String].self, forKey: .order)) ?? nil
        order = names.map { $0.compactMap(ButtonID.init(rawValue:)) } ?? f.order
        let offNames = (try? c.decodeIfPresent([String].self, forKey: .off)) ?? nil
        off = offNames.map { $0.compactMap(ButtonID.init(rawValue:)) } ?? []
        stayAway = (try? c.decodeIfPresent([AwayApp].self, forKey: .stayAway)) ?? f.stayAway
        openAtLogin = (try? c.decodeIfPresent(Bool.self, forKey: .openAtLogin)) ?? f.openAtLogin
        clockCities = (try? c.decodeIfPresent([String].self, forKey: .clockCities)) ?? WorldClock.defaultShown
        orderLocked = (try? c.decodeIfPresent(Bool.self, forKey: .orderLocked)) ?? true
        normalise()
    }

    /// Every button exactly once in `order` (new buttons go to the end); `off` without doubles.
    public mutating func normalise() {
        var seen = Set<ButtonID>()
        order = order.filter { seen.insert($0).inserted }
        order += ButtonID.allCases.filter { !seen.contains($0) }
        var seenOff = Set<ButtonID>()
        off = off.filter { seenOff.insert($0).inserted }
    }

    /// The buttons that may show, in the user's order.
    public var shown: [ButtonID] { order.filter { !off.contains($0) } }

    /// A button's fixed number key (1–9): its place among the switched-on buttons in the user's order.
    /// The same button always has the same number, whatever else the list shows; past the ninth there is none.
    public func number(of b: ButtonID) -> Int? {
        guard let i = shown.firstIndex(of: b), i < 9 else { return nil }
        return i + 1
    }

    /// Apps where a drag draws (not marks text): reading by ⌘C there makes the app copy and then
    /// gets its clipboard swapped back (AMS Hand Over lost the box he had just drawn, 10 Dec 2026).
    /// Always away, whatever the list in Settings says.
    public static let alwaysAway: Set<String> = ["com.schabbauer.amshandovermac"]

    /// True when the list must not appear by itself in this app.
    public func staysAway(bundleID: String?, name: String?) -> Bool {
        if let bundleID, Self.alwaysAway.contains(bundleID.lowercased()) { return true }
        let n = (name ?? "").lowercased()
        return stayAway.contains { a in
            if let bundleID, !a.id.isEmpty, a.id.caseInsensitiveCompare(bundleID) == .orderedSame { return true }
            let an = a.name.lowercased()
            if an.isEmpty || n.isEmpty { return false }
            if an == n { return true }
            return an.count >= 6 && n.count >= 6 && (n.contains(an) || an.contains(n))
        }
    }
}
