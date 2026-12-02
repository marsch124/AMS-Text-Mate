import XCTest
@testable import TextMateCore

final class NumberTests: XCTestCase {
    func testFixedNumbersFollowTheUsersOrder() {
        var s = TextMateSettings.fresh
        XCTAssertEqual(s.number(of: .uppercase), 1)
        XCTAssertEqual(s.number(of: .calendar), 7)
        XCTAssertEqual(s.number(of: .spelling), 9)
        XCTAssertNil(s.number(of: .currency))          // past the ninth: no number
        s.off = [.lowercase]
        XCTAssertEqual(s.number(of: .search), 2)       // a switched-off button gives its number away
        XCTAssertNil(s.number(of: .lowercase))
    }

    func testTheListFollowsTheUsersOrder() {
        let c = Context(text: "Karin", editable: false, clipboardHasText: false, misspelled: false, pathExists: false)
        XCTAssertEqual(Fit.buttons(for: c, enabled: [.calendar, .search, .paragon]), [.calendar, .search, .paragon])
    }
}
