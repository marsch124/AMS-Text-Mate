import XCTest
@testable import TextMateCore

final class ListKeysTests: XCTestCase {
    func testPlainTypingNeverPicksALine() {
        func belongs(_ kind: ListKeys.Kind?, option: Bool = false, command: Bool = false, control: Bool = false, shift: Bool = false) -> Bool {
            ListKeys.belongsToList(kind, option: option, command: command, control: control, shift: shift)
        }
        // A plain C or 3 over a marked text is typing, not a button.
        XCTAssertFalse(belongs(.letter))
        XCTAssertFalse(belongs(.number))
        // Option + C picks the lettered line; other held keys belong to the app in front.
        XCTAssertTrue(belongs(.letter, option: true))
        XCTAssertFalse(belongs(.letter, option: true, command: true))
        XCTAssertFalse(belongs(.letter, option: true, control: true))
        XCTAssertFalse(belongs(.letter, option: true, shift: true))
        // Option + 8 is "[" on a Swedish keyboard: a number needs Control + Option.
        XCTAssertFalse(belongs(.number, option: true))
        XCTAssertFalse(belongs(.number, control: true))
        XCTAssertTrue(belongs(.number, option: true, control: true))
        XCTAssertFalse(belongs(.number, option: true, control: true, shift: true))
        // A key the list does not show is never the list's.
        XCTAssertFalse(belongs(nil, option: true))
        // Escape closes the list with nothing held.
        XCTAssertTrue(belongs(.escape))
        XCTAssertFalse(belongs(.escape, option: true))
        XCTAssertEqual(ListKeys.label(letter: "C"), "⌥C")
        XCTAssertEqual(ListKeys.label(number: 3), "⌃⌥3")
    }
}
