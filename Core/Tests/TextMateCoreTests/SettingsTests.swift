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
        XCTAssertTrue(s.staysAway(bundleID: "com.schabbauer.AMSHandOverMac", name: "AMS Hand Over Mac"))   // always, even with an empty list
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
        XCTAssertEqual(letters.sorted(), ["A", "C", "D", "I", "L", "M", "N", "O", "P", "R", "S", "T", "U", "W", "X", "Y"])
        XCTAssertEqual(Set(letters).count, letters.count)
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
        XCTAssertEqual(s.shown.first, .otherWords)
    }
}

/// 0.2: which of the ten new buttons show for which marked text.
final class NewButtonFitTests: XCTestCase {
    private func fit(_ text: String, editable: Bool = false, speaking: Bool = false) -> Set<ButtonID> {
        let c = Context(text: text, editable: editable, clipboardHasText: false, misspelled: false, pathExists: false, speaking: speaking)
        return Set(Fit.buttons(for: c))
    }
    private let new: Set<ButtonID> = [.dateInfo, .addUp, .percent, .vat, .count, .tidy, .map, .parcel, .speak, .newMail]

    func testEachNewButtonHasItsText() {
        XCTAssertEqual(fit("14 March 2027").intersection(new), [.dateInfo])
        XCTAssertEqual(fit("Rent 8 500\nPower 640\nPhone 299").intersection(new), [.addUp, .speak])
        XCTAssertEqual(fit("15% of 240").intersection(new), [.percent])
        XCTAssertEqual(fit("1 250 kr").intersection(new), [.vat])
        XCTAssertEqual(fit("Drottninggatan 12, 602 24 Norrköping").intersection(new), [.map])
        XCTAssertEqual(fit("Milk\nBread\nCoffee  beans").intersection(new), [.speak])   // a list: nothing to tidy, too short to count
        XCTAssertEqual(fit("1Z999AA10123456784").intersection(new), [.parcel])
        XCTAssertEqual(fit("karin@example.se").intersection(new), [.newMail])
        XCTAssertEqual(fit("one two three four five").intersection(new), [.count, .speak])
        XCTAssertEqual(fit("a line broken\nby a PDF copy").intersection(new), [.count, .tidy, .speak])
        XCTAssertEqual(fit("hello").intersection(new), [])
        XCTAssertTrue(fit("hello", speaking: true).contains(.speak))   // "Stop reading" shows for any marking
        XCTAssertTrue(fit("6 p.m. Pacific").contains(.worldClock))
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

    /// 0.1.6: a date in the marking gives each line its own day and that day's summer or winter time.
    func testDates() {
        let now = Date(timeIntervalSince1970: 1_736_942_400)   // Wednesday 15 January 2025, 12:00 UTC
        let sthlm = TimeZone(identifier: "Europe/Stockholm")!
        func go(_ t: String, _ show: [String] = ["Stockholm"]) -> String? { WorldClock.convert(t, now: now, local: sthlm, show: show) }
        let dec = "Sun 7 Dec 18:00 Los Angeles\nMon 8 Dec 03:00 Stockholm"
        // no year written, read on 15 January: the 7 December 39 days back (a Saturday)
        let last = "Sat 7 Dec 18:00 Los Angeles\nSun 8 Dec 03:00 Stockholm"
        XCTAssertEqual(go("December 7, 6 p.m. Pacific"), last)
        XCTAssertEqual(go("Sunday, December 7, 2025 at 6 p.m. Pacific Standard Time"), dec)
        XCTAssertEqual(go("7 Dec 6 pm PT"), last)
        XCTAssertEqual(WorldClock.convert("7 Dec 6 pm PT", now: now, local: sthlm, show: ["Stockholm"], shortDay: true), "Sat 18:00 Los Angeles\nSun 03:00 Stockholm")
        XCTAssertEqual(go("Dec. 7th 6pm (PT)"), last)
        XCTAssertEqual(go("2025-12-07 18:00 Los Angeles"), dec)
        // summer time on that day: Los Angeles UTC−7, Stockholm UTC+2
        XCTAssertEqual(go("July 1, 6 p.m. Pacific"), "Tue 1 Jul 18:00 Los Angeles\nWed 2 Jul 03:00 Stockholm")
        // the weeks between the American and the European clock change: 5 hours apart, not 6
        XCTAssertEqual(go("20 March 3 pm Eastern"), "Thu 20 Mar 15:00 New York\nThu 20 Mar 20:00 Stockholm")
        XCTAssertEqual(go("tomorrow 3 pm EST"), "Thu 16 Jan 15:00 New York\nThu 16 Jan 21:00 Stockholm")
        XCTAssertEqual(go("Tuesday, 6 p.m. Pacific"), "Tue 21 Jan 18:00 Los Angeles\nWed 22 Jan 03:00 Stockholm")
        XCTAssertEqual(go("6 p.m. Pacific on Wednesday"), "Wed 15 Jan 18:00 Los Angeles\nThu 16 Jan 03:00 Stockholm")
        XCTAssertEqual(go("7 december kl 18:00"), "Sat 7 Dec 18:00 Stockholm")
        XCTAssertEqual(go("January 2, 3 pm EST"), "Thu 2 Jan 15:00 New York\nThu 2 Jan 21:00 Stockholm")      // 13 days back: still this year
        XCTAssertEqual(go("June 30, 2024 3 pm EST"), "Sun 30 Jun 15:00 New York\nSun 30 Jun 21:00 Stockholm")  // a written year is kept
        XCTAssertEqual(go("December 29, 3 pm EST"), "Sun 29 Dec 15:00 New York\nSun 29 Dec 21:00 Stockholm")   // 17 days back: last month's
        XCTAssertEqual(go("June 30 3 pm Eastern"), "Mon 30 Jun 15:00 New York\nMon 30 Jun 21:00 Stockholm")     // the coming one
        XCTAssertEqual(go("Sat, Dec 7 6pm PT"), last)
        XCTAssertEqual(go("Fri 6 pm PT"), "Fri 17 Jan 18:00 Los Angeles\nSat 18 Jan 03:00 Stockholm")
        XCTAssertEqual(go("Oct 17 3 pm EST"), "Thu 17 Oct 15:00 New York\nThu 17 Oct 21:00 Stockholm")   // exactly 90 days back, across a clock change
        XCTAssertEqual(go("Feb 29 3 pm EST"), "Tue 29 Feb 15:00 New York\nTue 29 Feb 21:00 Stockholm")   // the next leap day, 2028
        XCTAssertEqual(go("7 december 18.30"), "Sat 7 Dec 18:30 Stockholm")
        XCTAssertNil(go("Monday 10.30"))                        // a day word and a dotted number: a price
        XCTAssertNil(go("February 30, 3 pm EST"))               // no such day
        XCTAssertEqual(go("May 6 pm EST"), nil)                 // "May" is no place; "6 pm" is not a day
        XCTAssertEqual(go("18:12 Los Angeles"), "18:12 Los Angeles\n03:12 Stockholm +1d")   // no date: as before
    }

    /// 0.2: from–to times, written offsets, the time left, and the event in the Mac's own time.
    func testRangesOffsetsLeftEvent() {
        let now = Date(timeIntervalSince1970: 1_736_942_400)   // Wednesday 15 January 2025, 12:00 UTC = 13:00 in Stockholm
        let sthlm = TimeZone(identifier: "Europe/Stockholm")!
        func go(_ t: String, left: Bool = false) -> String? { WorldClock.convert(t, now: now, local: sthlm, show: ["Stockholm"], timeLeft: left) }
        let office = "09:00–17:00 New York\n15:00–23:00 Stockholm"
        XCTAssertEqual(go("9 a.m.–5 p.m. ET"), office)
        XCTAssertEqual(go("9–5 pm ET"), office)
        XCTAssertEqual(go("9:00 am to 5:00 pm Eastern Time"), office)
        XCTAssertEqual(go("09:00-17:00 New York"), office)
        XCTAssertEqual(go("2-4 pm ET"), "14:00–16:00 New York\n20:00–22:00 Stockholm")
        XCTAssertEqual(go("7 Dec 2025 18:00-19:00 PT"), "Sun 7 Dec 18:00–19:00 Los Angeles\nMon 8 Dec 03:00–04:00 Stockholm")
        XCTAssertEqual(go("kl 14.00-15.30"), "14:00–15:30 Stockholm")
        XCTAssertEqual(go("8 Dec 2025 9-5 pm ET"), "Mon 8 Dec 09:00–17:00 New York\nMon 8 Dec 15:00–23:00 Stockholm")   // the 8th, not "Dec 9"
        XCTAssertNil(go("12.50-13.50"))          // two prices
        XCTAssertNil(go("7-9"))                  // no time
        XCTAssertNil(go("9-5 pm Pacifica"))      // an unknown place
        XCTAssertEqual(go("3 pm UTC+2"), "15:00 UTC+2\n14:00 Stockholm")
        XCTAssertEqual(go("15:00 GMT-5"), "15:00 UTC−5\n21:00 Stockholm")
        XCTAssertEqual(go("9:30 UTC+5:30"), "09:30 UTC+5:30\n05:00 Stockholm")
        XCTAssertEqual(go("3 pm UTC"), "15:00 UTC\n16:00 Stockholm")
        XCTAssertNil(go("3 pm UTC+2 Berlin"))    // an offset and a place
        XCTAssertEqual(go("6 p.m. Pacific", left: true), "18:00 Los Angeles\n03:00 Stockholm +1d\nin 14 h")
        XCTAssertEqual(go("7:10 am ET", left: true), "07:10 New York\n13:10 Stockholm\nin 10 min")
        XCTAssertEqual(go("6 am ET", left: true), "06:00 New York\n12:00 Stockholm\n1 h ago")
        XCTAssertEqual(go("20 March 3 pm Eastern", left: true), "Thu 20 Mar 15:00 New York\nThu 20 Mar 20:00 Stockholm\nin 64 days")
        XCTAssertEqual(WorldClock.left(from: now, to: now.addingTimeInterval(250 * 60)), "in 4 h 10 min")

        let event = WorldClock.localEvent("December 7, 2025 6 p.m. Pacific", now: now, local: sthlm)
        XCTAssertEqual(event?.text, "Event 8 Dec 03:00")
        XCTAssertEqual(event?.label, "Mon 03:00")
        XCTAssertEqual(WorldClock.localEvent("9–5 pm ET", now: now, local: sthlm)?.text, "Event 15 Jan 15:00-23:00")
        XCTAssertNil(WorldClock.localEvent("kl 15:00", now: now, local: sthlm))         // no other place
        XCTAssertNil(WorldClock.localEvent("15:00 CET", now: now, local: sthlm))        // the Mac's own time
        XCTAssertNil(WorldClock.localEvent("Lunch with Karin Fri 12:30", now: now, local: sthlm))
    }

    func testDateInfo() {
        let now = Date(timeIntervalSince1970: 1_736_942_400)   // Wednesday 15 January 2025
        let sthlm = TimeZone(identifier: "Europe/Stockholm")!
        func go(_ t: String) -> String? { DateInfo.answer(t, now: now, zone: sthlm) }
        XCTAssertEqual(go("14 March 2027"), "Sun 14 Mar 2027\nin 788 days · week 10")
        XCTAssertEqual(go("Sunday, March 14, 2027"), "Sun 14 Mar 2027\nin 788 days · week 10")
        XCTAssertEqual(go("2025-01-16"), "Thu 16 Jan 2025\ntomorrow · week 3")
        XCTAssertEqual(go("15 januari"), "Wed 15 Jan 2025\ntoday · week 3")
        XCTAssertEqual(go("Dec 29"), "Sun 29 Dec 2024\n17 days ago · week 52")
        XCTAssertNil(go("14 March 2027 at 3 pm"))   // a time too: that is the Time zones button
        XCTAssertNil(go("meet on 14 March"))
        XCTAssertNil(go("tomorrow"))
        XCTAssertNil(go("30 February"))
    }
}
