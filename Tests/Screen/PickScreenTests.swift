import XCTest

/// 0.4.1: the city list of Settings › General, opened by its identifier, typed in, picked. Demo copy (no real
/// settings). It opens a window and quits a running AMS Text Mate, so it is run only when the Mac is free.
final class PickScreenTests: XCTestCase {
    func testChooseACity() {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        let button = app.buttons["settings.cities"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.click()
        let search = app.textFields["settings.cities-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.typeText("toky")
        app.buttons["settings.cities-row-Tokyo"].click()
        app.buttons["settings.cities-cancel"].click()
        XCTAssertTrue((app.staticTexts["settings.cities.shown"].value as? String ?? "").contains("Tokyo"))
    }
}
