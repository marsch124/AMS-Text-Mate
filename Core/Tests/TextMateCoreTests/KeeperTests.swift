import XCTest
@testable import TextMateCore

final class KeeperTests: XCTestCase {
    func testKeeperRules() {
        // The earlier copy stays; same start time: the smaller process number is earlier.
        let me = OneCopy.Copy(started: 100, pid: 50)
        let older = OneCopy.Copy(started: 90, pid: 70)
        let newer = OneCopy.Copy(started: 110, pid: 10)
        let tie = OneCopy.Copy(started: 100, pid: 40)
        XCTAssertEqual(OneCopy.earlier(than: me, among: [older, newer, tie]), [older, tie])

        // The start order names the app, restarts it after a crash but not after Quit.
        let order = Keeper.plist(executable: "/Applications/AMS Text Mate.app/Contents/MacOS/AMS Text Mate", bundleID: "com.schabbauer.AMSTextMate")
        XCTAssertEqual(order["Label"] as? String, "com.schabbauer.AMSTextMate.keeper")
        XCTAssertEqual((order["KeepAlive"] as? [String: Bool])?["SuccessfulExit"], false)

        // A copy hands over only when wanted, opened by hand, not plain, and in Applications.
        XCTAssertTrue(Keeper.handsOver(wanted: true, openedByKeeper: false, plain: false, inApplications: true))
        XCTAssertFalse(Keeper.handsOver(wanted: false, openedByKeeper: false, plain: false, inApplications: true))
        XCTAssertFalse(Keeper.handsOver(wanted: true, openedByKeeper: true, plain: false, inApplications: true))
        XCTAssertFalse(Keeper.handsOver(wanted: true, openedByKeeper: false, plain: true, inApplications: true))
        XCTAssertFalse(Keeper.handsOver(wanted: true, openedByKeeper: false, plain: false, inApplications: false))
    }
}
