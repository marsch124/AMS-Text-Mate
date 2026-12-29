import XCTest
@testable import TextMateCore

final class TextMateCoreTests: XCTestCase {
    private func ctx(_ t: String, editable: Bool = false, clip: Bool = false, miss: Bool = false, path: Bool = false) -> Context {
        Context(text: t, editable: editable, clipboardHasText: clip, misspelled: miss, pathExists: path)
    }

    func testFit() {
        XCTAssertEqual(Fit.buttons(for: ctx("  ")), [])
        XCTAssertEqual(Fit.buttons(for: ctx("Karin")), [.uppercase, .lowercase, .search, .translate, .dictionary, .paragon, .calendar, .lexicon, .youtube, .images, .askClaude])
        XCTAssertEqual(Fit.buttons(for: ctx("hello", editable: true, clip: true, miss: true)),
                       [.pastePlain, .uppercase, .spelling, .search, .translate, .dictionary, .paragon, .calendar, .lexicon,
                        .youtube, .images, .askClaude, .otherWords])
        XCTAssertEqual(Fit.buttons(for: ctx("b\na", editable: true)).prefix(2), [.uppercase, .sortLines][...])
        XCTAssertTrue(Fit.buttons(for: ctx("ABC", editable: true)).contains(.lowercase))
        XCTAssertFalse(Fit.buttons(for: ctx("ABC", editable: true)).contains(.uppercase))
        XCTAssertTrue(Fit.buttons(for: ctx("12 * 3")).contains(.calculate))
        XCTAssertTrue(Fit.buttons(for: ctx("5 kg")).contains(.convert))
        XCTAssertTrue(Fit.buttons(for: ctx("€79")).contains(.currency))
        XCTAssertFalse(Fit.buttons(for: ctx("79 kr")).contains(.currency))
        XCTAssertTrue(Fit.buttons(for: ctx("see xkcd.com/1234")).contains(.openLink))
        XCTAssertTrue(Fit.buttons(for: ctx("/Users/sam/notes.txt", path: true)).contains(.revealInFinder))
        XCTAssertFalse(Fit.buttons(for: ctx("/Users/sam/notes.txt")).contains(.revealInFinder))
        XCTAssertEqual(Fit.buttons(for: ctx("Karin"), enabled: [.search, .calendar]), [.search, .calendar])
    }

    func testTransform() {
        XCTAssertEqual(Transform.uppercase("Karin"), "KARIN")
        XCTAssertEqual(Transform.lowercase("KaRin"), "karin")
        XCTAssertEqual(Transform.sortLines("pear\nApple\nfig10\nfig9\n"), "Apple\nfig9\nfig10\npear\n")
        XCTAssertEqual(Transform.sortLines("b\r\na"), "a\r\nb")
        XCTAssertEqual(Transform.sortLines("b\n\na"), "\na\nb")
    }

    func testCalc() {
        XCTAssertEqual(Calc.evaluate("12 * (3 + 4)"), 84)
        XCTAssertEqual(Calc.evaluate("3,5 × 2"), 7)
        XCTAssertEqual(Calc.evaluate("1 200 + 3"), 1203)
        XCTAssertEqual(Calc.evaluate("2^3"), 8)
        XCTAssertEqual(Calc.evaluate("-2 + 5"), 3)
        XCTAssertEqual(Calc.evaluate("200 + 10%"), 200.1)
        XCTAssertEqual(Calc.evaluate("10 ÷ 4"), 2.5)
        XCTAssertEqual(Calc.evaluate("10-5"), 5)
        XCTAssertNil(Calc.evaluate("42"))
        XCTAssertNil(Calc.evaluate("5 / 0"))
        XCTAssertNil(Calc.evaluate("2026-12-01"))
        XCTAssertNil(Calc.evaluate("011-12 34 56"))
        XCTAssertNil(Calc.evaluate("2 +"))
        XCTAssertNil(Calc.evaluate("hello"))
        XCTAssertEqual(Calc.format(147), "147")
        XCTAssertEqual(Calc.format(1.0 / 3), "0.333333")
        XCTAssertEqual(Calc.format(2.5), "2.5")
    }

    func testUnits() {
        XCTAssertEqual(Units.convert("12 kg")?.text, "26.5 lb")
        XCTAssertEqual(Units.convert("1,5 kg")?.text, "3.31 lb")
        XCTAssertEqual(Units.convert("100°F")?.text, "37.8 °C")
        XCTAssertEqual(Units.convert("-40 C")?.text, "-40 °F")
        XCTAssertEqual(Units.convert("10 miles")?.unit, "km")
        XCTAssertEqual(Units.convert("100 km/h")?.unit, "mph")
        XCTAssertEqual(Units.convert("5 in")?.text, "12.7 cm")
        XCTAssertNil(Units.convert("5 apples"))
        XCTAssertNil(Units.convert("kg"))
    }

    func testMoney() {
        XCTAssertEqual(Money.parse("€79"), Money.Amount(value: 79, code: "EUR"))
        XCTAssertEqual(Money.parse("79 EUR")?.code, "EUR")
        XCTAssertEqual(Money.parse("USD 79")?.value, 79)
        XCTAssertEqual(Money.parse("$12.50")?.value, 12.5)
        XCTAssertEqual(Money.parse("£5")?.code, "GBP")
        XCTAssertEqual(Money.parse("1 200,50 kr"), Money.Amount(value: 1200.5, code: "SEK"))
        XCTAssertEqual(Money.parse("1,299.00 USD")?.value, 1299)
        XCTAssertEqual(Money.parse("1.299,00 NOK")?.value, 1299)
        XCTAssertNil(Money.parse("buy €79"))
        XCTAssertNil(Money.parse("79"))
        XCTAssertNil(Money.parse("79 XYZ"))
        XCTAssertEqual(Money.format(sek: 869.2), "869 kr")
        XCTAssertEqual(Money.format(sek: 12480), "12 480 kr")
        XCTAssertEqual(Money.format(sek: 5.5), "5,50 kr")
    }

    func testLinks() {
        let t = "Go to xkcd.com/1234, or (https://example.se/a?b=1). Also www.example.se and xkcd.com/1234 again."
        XCTAssertEqual(Links.find(in: t).map(\.absoluteString),
                       ["https://xkcd.com/1234", "https://example.se/a?b=1", "https://www.example.se"])
        XCTAssertTrue(Links.find(in: "3.5 report.pdf notes.md photo.jpg").isEmpty)
        XCTAssertTrue(Links.find(in: "write karin@example.se now").isEmpty)
        XCTAssertTrue(Links.find(in: "e.g. this").isEmpty)
    }

    func testPaths() {
        XCTAssertTrue(Paths.looksLikePath("/Users/sam/Documents"))
        XCTAssertTrue(Paths.looksLikePath("  \"~/Documents/a b.txt\"  "))
        XCTAssertFalse(Paths.looksLikePath("Documents/a"))
        XCTAssertFalse(Paths.looksLikePath("/a\n/b"))
        XCTAssertEqual(Paths.expanded("~/Notes", home: "/Users/sam"), "/Users/sam/Notes")
        XCTAssertEqual(Paths.expanded("/tmp/x", home: "/Users/sam"), "/tmp/x")
    }

    func testOutgoing() {
        XCTAssertEqual(Outgoing.oneLine("  Call  Karin\n tomorrow \n"), "Call Karin tomorrow")
        XCTAssertEqual(Outgoing.paragon("Call Karin\n& Sam?")?.absoluteString,
                       "amspara://capture?text=Call%20Karin%20%26%20Sam%3F&target=inbox")
        XCTAssertEqual(Outgoing.calendar(" Lunch\nwith Karin ")?.absoluteString,
                       "amscalendarmenu://new?text=Lunch%0Awith%20Karin")
        XCTAssertEqual(Outgoing.search("a+b=c #1/2")?.absoluteString,
                       "https://www.google.com/search?q=a%2Bb%3Dc%20%231%2F2")
    }

    func testLexicon() {
        XCTAssertTrue(Lexicon.fits(" \"Ada Lovelace\". "))
        XCTAssertFalse(Lexicon.fits("one two three four five"))
        XCTAssertFalse(Lexicon.fits("2026"))
        XCTAssertEqual(Lexicon.summaryURL("Ada Lovelace", lang: "en")?.absoluteString,
                       "https://en.wikipedia.org/api/rest_v1/page/summary/Ada_Lovelace?redirect=true")
        let ok = #"{"type":"standard","title":"Ada Lovelace","extract":"English mathematician.","content_urls":{"desktop":{"page":"https://en.wikipedia.org/wiki/Ada_Lovelace"}}}"#
        XCTAssertEqual(Lexicon.parse(Data(ok.utf8))?.text, "English mathematician.")
        XCTAssertEqual(Lexicon.parse(Data(ok.utf8))?.page?.absoluteString, "https://en.wikipedia.org/wiki/Ada_Lovelace")
        XCTAssertNil(Lexicon.parse(Data(ok.utf8))?.picture)
        let pic = #"{"type":"standard","title":"Ada","extract":"x","thumbnail":{"source":"https://upload.wikimedia.org/a.jpg"}}"#
        XCTAssertEqual(Lexicon.parse(Data(pic.utf8))?.picture?.absoluteString, "https://upload.wikimedia.org/a.jpg")
        XCTAssertNil(Lexicon.parse(Data(#"{"type":"disambiguation","extract":"Mercury may refer to"}"#.utf8)))
        XCTAssertEqual(Lexicon.parseSearch(Data(#"{"query":{"search":[{"title":"Pet"},{"title":"Pets (film)"}]}}"#.utf8)), ["Pet", "Pets (film)"])
        XCTAssertEqual(Lexicon.parseArticle(Data(#"{"query":{"pages":[{"title":"Pet","extract":"A pet is an animal."}]}}"#.utf8)), "A pet is an animal.")
        XCTAssertEqual(Lexicon.blocks("Intro.\n\n== History ==\nOld.\n== Empty ==\n=== Also empty ===\n== See also =="),
                       [.init(heading: false, text: "Intro."), .init(heading: true, text: "History"), .init(heading: false, text: "Old.")])
        XCTAssertTrue(Lexicon.searchAPIURL("pets", lang: "en")!.absoluteString.contains("srsearch=pets"))
        XCTAssertTrue(Fit.buttons(for: Context(text: "Norrköping", editable: false, clipboardHasText: false, misspelled: false, pathExists: false), enabled: [.lexicon]) == [.lexicon])
    }
}
