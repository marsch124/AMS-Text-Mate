import XCTest
@testable import TextMateCore

final class SettingsTests: XCTestCase {
    func testSettings() throws {
        // A file from an older or newer version: missing parts and unknown buttons never break reading.
        let old = #"{"order":["search","hologram","paragon"],"off":["search","search"]}"#.data(using: .utf8)!
        let s = try JSONDecoder().decode(TextMateSettings.self, from: old)
        XCTAssertTrue(s.barOn)
        XCTAssertEqual(s.order.count, ButtonID.allCases.count)
        XCTAssertEqual(Array(s.order.prefix(2)), [.search, .paragon])
        XCTAssertEqual(s.off, [.search])
        XCTAssertFalse(s.shown.contains(.search))
        XCTAssertEqual(s.stayAway, TextMateSettings.freshAway)
        let again = try JSONDecoder().decode(TextMateSettings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(again, s)
        // Staying away: by identifier, by name, and by a name inside a longer name.
        XCTAssertTrue(s.staysAway(bundleID: "com.apple.FinalCut", name: "Final Cut Pro"))
        XCTAssertTrue(s.staysAway(bundleID: "com.example.other", name: "Autodesk Fusion 360"))
        XCTAssertFalse(s.staysAway(bundleID: "com.apple.Notes", name: "Notes"))
        XCTAssertFalse(s.staysAway(bundleID: nil, name: nil))
    }

    func testRates() {
        let xml = #"<Cube><Cube time="2026-12-01"><Cube currency="USD" rate="1.10"/><Cube currency="SEK" rate="11.00"/></Cube></Cube>"#.data(using: .utf8)!
        let r = Rates.parse(ecbXML: xml)
        XCTAssertEqual(r["EUR"], 1)
        XCTAssertEqual(Rates.sek(Money.Amount(value: 79, code: "EUR"), rates: r)!, 869, accuracy: 0.001)
        XCTAssertEqual(Rates.sek(Money.Amount(value: 110, code: "USD"), rates: r)!, 1100, accuracy: 0.001)
        XCTAssertNil(Rates.sek(Money.Amount(value: 5, code: "GBP"), rates: r))
        XCTAssertTrue(Rates.parse(ecbXML: Data("nonsense".utf8)).isEmpty)
    }
}

final class BarPlaceTests: XCTestCase {
    func testBarPlace() {
        let screen = CGRect(x: 0, y: 0, width: 1312, height: 820)
        let size = CGSize(width: 186, height: 150)
        // Room above: 6 points over the text, centred on it.
        let a = BarPlace.origin(size: size, anchor: CGRect(x: 600, y: 400, width: 100, height: 18), screen: screen)
        XCTAssertTrue(a.above)
        XCTAssertEqual(a.origin, CGPoint(x: 557, y: 424))
        // No room above: under the text.
        let b = BarPlace.origin(size: size, anchor: CGRect(x: 600, y: 780, width: 100, height: 18), screen: screen)
        XCTAssertFalse(b.above)
        XCTAssertEqual(b.origin.y, 780 - 6 - 150)
        // Never outside the screen's left edge.
        XCTAssertEqual(BarPlace.origin(size: size, anchor: CGRect(x: 0, y: 300, width: 20, height: 18), screen: screen).origin.x, 6)
        XCTAssertEqual(BarPlace.pointerAnchor(down: CGPoint(x: 300, y: 500), up: CGPoint(x: 420, y: 500)), CGRect(x: 300, y: 491, width: 120, height: 18))
        XCTAssertTrue(BarPlace.believable(CGRect(x: 300, y: 491, width: 120, height: 18), up: CGPoint(x: 430, y: 500)))
        XCTAssertFalse(BarPlace.believable(CGRect(x: 0, y: 0, width: 50, height: 18), up: CGPoint(x: 430, y: 500)))
    }
}

final class TranslateWayTests: XCTestCase {
    func testTranslateWay() {
        // English goes to Swedish, everything else to English.
        XCTAssertEqual(TranslateWay.way(detected: "en", short: false, goodSwedish: false, goodEnglish: true)?.target, "sv")
        XCTAssertEqual(TranslateWay.way(detected: "sv", short: false, goodSwedish: true, goodEnglish: false)?.target, "en")
        XCTAssertEqual(TranslateWay.way(detected: "de", short: false, goodSwedish: false, goodEnglish: false)?.source, "de")
        // A short word: the dictionaries decide, whatever the guess says.
        let word = TranslateWay.way(detected: "sv", short: true, goodSwedish: false, goodEnglish: true)
        XCTAssertEqual(word?.source, "en"); XCTAssertEqual(word?.target, "sv")
        // Good in both: the guess decides. No guess at all: no translation is tried.
        XCTAssertEqual(TranslateWay.way(detected: "sv", short: true, goodSwedish: true, goodEnglish: true)?.target, "en")
        XCTAssertNil(TranslateWay.way(detected: nil, short: true, goodSwedish: false, goodEnglish: false))
    }
}

final class LetterKeyTests: XCTestCase {
    func testLettersAreUniqueAndOnlySix() {
        let letters = ButtonID.allCases.compactMap(\.letter)
        XCTAssertEqual(letters.sorted(), ["C", "D", "L", "P", "T", "U", "W"])
        XCTAssertEqual(ButtonID.paragon.letter, "P")
        XCTAssertNil(ButtonID.pastePlain.letter)
    }
}

final class LockedOrderTests: XCTestCase {
    func testLockedByDefaultAndOrderIsTheUsers() {
        var s = TextMateSettings.fresh
        XCTAssertTrue(s.orderLocked)
        s.order = s.order.reversed()
        s.off = [.currency]
        XCTAssertEqual(s.shown.first, .worldClock)
    }
}

final class WorldClockTests: XCTestCase {
    func testUSTimeToStockholm() {
        // 15 January 2027, 12:00 UTC (winter: New York UTC−5, Stockholm UTC+1)
        let now = Date(timeIntervalSince1970: 1_736_942_400 + 86_400 * 0)
        let out = WorldClock.convert("3 pm EST", now: now, local: TimeZone(identifier: "Europe/Stockholm")!, show: ["Stockholm"])
        XCTAssertEqual(out, "15:00 New York\n21:00 Stockholm")
        XCTAssertEqual(WorldClock.convert("11:30 pm New York", now: now, local: TimeZone(identifier: "Europe/Stockholm")!, show: ["Stockholm"]), "23:30 New York\n05:30 Stockholm +1d")
        XCTAssertNil(WorldClock.convert("15", now: now, show: ["Stockholm"]))
        XCTAssertNil(WorldClock.convert("hello 3 pm", now: now, show: ["Stockholm"]))
    }

    /// 0.1.5: zone words ("Pacific"), an added "Time", filler words, brackets and a line break in the marking.
    func testZoneWords() {
        let now = Date(timeIntervalSince1970: 1_736_942_400)   // winter: Los Angeles UTC−8, Stockholm UTC+1
        let sthlm = TimeZone(identifier: "Europe/Stockholm")!
        func go(_ t: String) -> String? { WorldClock.convert(t, now: now, local: sthlm, show: ["Stockholm"]) }
        let want = "18:00 Los Angeles\n03:00 Stockholm +1d"
        XCTAssertEqual(go("6 p.m. Pacific"), want)
        XCTAssertEqual(go("6 p.m.\nPacific."), want)
        XCTAssertEqual(go("6\u{00A0}p.m. Pacific Time"), want)
        XCTAssertEqual(go("at 6 pm (PT)"), want)
        XCTAssertEqual(go("6:00 PM Pacific Standard Time"), want)
        XCTAssertEqual(go("3 pm Eastern"), "15:00 New York\n21:00 Stockholm")
        XCTAssertEqual(go("3 pm in New York"), "15:00 New York\n21:00 Stockholm")
        XCTAssertEqual(go("2 p.m. Central"), "14:00 Chicago\n21:00 Stockholm")
        XCTAssertEqual(go("6 p.m. Pacific Time (PT)"), want)
        XCTAssertEqual(go("Tuesday, 6 p.m. Pacific"), want)
        XCTAssertEqual(go("6 p.m. Pacific on Tuesday"), want)
        XCTAssertEqual(go("6 pm Pacific Standard"), want)
        XCTAssertEqual(go("klockan 18:00"), "18:00 Stockholm")
        XCTAssertEqual(go("at 6 pm"), "18:00 Stockholm")
        XCTAssertEqual(go("klockan 18.30"), "18:30 Stockholm")
        XCTAssertEqual(go("15.30"), "15:30 Stockholm")     // as before
        XCTAssertNil(go("on 12.50"))            // a price, not a time
        XCTAssertNil(go("Today 2.50"))
        XCTAssertNil(go("in Los Angeles"))      // a place alone takes no filler word
        XCTAssertNotNil(go("Los Angeles"))      // as before
        XCTAssertNil(go("hello (PT) 6 pm"))
        XCTAssertNil(go("Version 2.10 Central"))
        XCTAssertNil(go("Pacific"))            // the word alone is not a place
        XCTAssertNil(go("6 p.m. Pacifica"))    // an unknown place stays unknown
    }
}
