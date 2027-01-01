import XCTest
@testable import TextMateCore

final class CityPickTests: XCTestCase {
    func testChoosingAndTakingOutKeepsTheOrder() {
        XCTAssertEqual(WorldClock.toggled("London", in: ["Stockholm"]), ["Stockholm", "London"])
        XCTAssertEqual(WorldClock.toggled("Stockholm", in: ["Stockholm", "London"]), ["London"])
        XCTAssertEqual(WorldClock.toggled("Gone City", in: ["Gone City", "London"]), ["London"])
    }
}
