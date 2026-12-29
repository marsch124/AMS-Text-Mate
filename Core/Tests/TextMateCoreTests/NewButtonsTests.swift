import XCTest
@testable import TextMateCore

/// The buttons added in 0.4: YouTube, Images, Ask Claude, Clean link, Collect, Other words.
final class NewButtonsTests: XCTestCase {
    private func fits(_ b: ButtonID, _ t: String, editable: Bool = false, clip: Bool = false) -> Bool {
        var c = Context(text: t, editable: editable, clipboardHasText: clip, misspelled: false, pathExists: false)
        c.canCollect = clip
        return Fit.buttons(for: c, enabled: [b]) == [b]
    }

    func testLookUpLinks() {
        XCTAssertEqual(Outgoing.youtube(" sourdough  starter\n")?.absoluteString, "https://www.youtube.com/results?search_query=sourdough%20starter")
        XCTAssertEqual(Outgoing.images("röd stuga")?.absoluteString, "https://www.google.com/search?tbm=isch&q=r%C3%B6d%20stuga")
        // Claude gets the text as it is, line breaks kept, and never more than its link can carry.
        XCTAssertEqual(Outgoing.askClaude("What is this?\nA & B")?.absoluteString, "claude://claude.ai/new?q=What%20is%20this%3F%0AA%20%26%20B")
        XCTAssertNil(Outgoing.askClaude("  \n"))
        let long = Outgoing.askClaude(String(repeating: "a", count: 20_000))!.absoluteString
        XCTAssertEqual(long.count, "claude://claude.ai/new?q=".count + Outgoing.claudeLimit)
        XCTAssertTrue(fits(.youtube, "sourdough starter"))
        XCTAssertFalse(fits(.youtube, "2026-12-29"))                              // no letter: nothing to search for
        XCTAssertFalse(fits(.images, String(repeating: "word ", count: 30)))      // a paragraph is not a search
        XCTAssertTrue(fits(.askClaude, String(repeating: "word ", count: 30)))
        XCTAssertEqual(ButtonID.search.letter, "S")
    }

    func testCleanLink() {
        XCTAssertEqual(CleanLink.clean("https://shop.example/item?id=7&utm_source=mail&utm_medium=x&fbclid=abc"), "https://shop.example/item?id=7")
        // The spaces round the link, a sentence's last sign and the part after # stay.
        XCTAssertEqual(CleanLink.clean(" https://news.example/story?utm_campaign=dec#top\n"), " https://news.example/story#top\n")
        XCTAssertEqual(CleanLink.clean("https://shop.example/item?id=7&utm_source=mail)."), "https://shop.example/item?id=7).")
        XCTAssertEqual(CleanLink.link(" https://shop.example/item?id=7&utm_source=mail).\n"), "https://shop.example/item?id=7")   // copied: the link alone
        // Nothing is re-written: Swedish letters, a + and an empty part stay exactly as marked.
        XCTAssertEqual(CleanLink.clean("https://köp.example/röd+stuga?färg=röd&&UTM_Source=x&b"), "https://köp.example/röd+stuga?färg=röd&&b")
        XCTAssertEqual(CleanLink.clean("https://user:pw@www.youtube.com:443/watch?v=abc&si=Q"), "https://user:pw@www.youtube.com:443/watch?v=abc")
        XCTAssertEqual(CleanLink.clean("https://youtu.be/abc123?si=XyZ&t=42"), "https://youtu.be/abc123?t=42")
        XCTAssertEqual(CleanLink.clean("https://shop.example/find?q=r%C3%B6d%20stuga&gclid=1"), "https://shop.example/find?q=r%C3%B6d%20stuga")
        // "si" means something on other sites; a link with nothing to cut, two links and plain words stay as they are.
        XCTAssertNil(CleanLink.clean("https://units.example/convert?si=metre"))
        XCTAssertNil(CleanLink.clean("https://shop.example/item?id=7"))
        XCTAssertNil(CleanLink.clean("https://a.example/?utm_source=x https://b.example/?utm_source=y"))
        XCTAssertNil(CleanLink.clean("utm_source=mail"))
        XCTAssertTrue(fits(.cleanLink, "https://shop.example/item?id=7&utm_source=mail"))
        XCTAssertFalse(fits(.cleanLink, "https://shop.example/item?id=7"))
    }

    func testCollect() {
        XCTAssertEqual(Collect.joined(copied: "Milk", adding: " Bread \n"), "Milk\nBread")
        XCTAssertEqual(Collect.joined(copied: "Milk\nBread\n\n", adding: "Eggs"), "Milk\nBread\nEggs")
        XCTAssertEqual(Collect.joined(copied: "", adding: "Eggs"), "Eggs")
        // Pressed twice on the same marking: added once.
        XCTAssertEqual(Collect.joined(copied: "Milk\nBread", adding: "Bread"), "Milk\nBread")
        XCTAssertEqual(Collect.joined(copied: "Milk", adding: "Milk"), "Milk")
        XCTAssertTrue(fits(.collect, "Eggs", clip: true))
        XCTAssertFalse(fits(.collect, "Eggs"))                                    // nothing copied yet: nothing to add to
    }

    func testOtherWords() {
        XCTAssertEqual(OtherWords.url(for: " Happy ")?.absoluteString, "https://api.datamuse.com/words?rel_syn=happy&max=12")
        let answer = #"[{"word":"glad","score":900},{"word":"happy","score":800},{"word":"Glad","score":700},{"word":"well-chosen","score":600},{"word":"felicitous","score":500}]"#.data(using: .utf8)!
        XCTAssertEqual(OtherWords.parse(answer, asked: "happy"), ["glad", "well-chosen", "felicitous"])
        let many = ("[" + (1...12).map { #"{"word":"w\#($0)"}"# }.joined(separator: ",") + "]").data(using: .utf8)!
        XCTAssertEqual(OtherWords.parse(many, asked: "happy").count, 5)                 // one column, like spelling
        // The space a double click marks after a word stays when the word is swapped.
        XCTAssertEqual(Transform.keepingEdges(of: " happy \n", around: "glad"), " glad \n")
        XCTAssertEqual(Transform.keepingEdges(of: "happy", around: "glad"), "glad")
        XCTAssertEqual(OtherWords.parse(answer, asked: "Happy"), ["Glad", "Well-chosen", "Felicitous"])
        XCTAssertEqual(OtherWords.parse("not an answer".data(using: .utf8)!, asked: "happy"), [])
        XCTAssertEqual(OtherWords.parse("[]".data(using: .utf8)!, asked: "happy"), [])
        // A click swaps the word, so only one plain word in text that can be typed in.
        XCTAssertTrue(fits(.otherWords, "happy", editable: true))
        XCTAssertFalse(fits(.otherWords, "happy"))
        XCTAssertFalse(fits(.otherWords, "very happy", editable: true))
    }
}
