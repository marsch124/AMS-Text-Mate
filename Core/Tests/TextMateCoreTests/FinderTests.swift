import XCTest
@testable import TextMateCore

final class AddressTests: XCTestCase {
    func testSwedishAndEnglishAddresses() {
        XCTAssertEqual(Address.find("Drottninggatan 12"), "Drottninggatan 12")
        XCTAssertNotNil(Address.find("Storgatan 5 B"))
        XCTAssertNotNil(Address.find("Kungsgatan 3, 602 20 Norrköping"))
        XCTAssertNotNil(Address.find("12 Baker Street, London"))
    }
    func testLinesBecomeOneLine() {
        XCTAssertEqual(Address.find("Storgatan 5\n602 20 Norrköping"), "Storgatan 5, 602 20 Norrköping")
    }
    func testNotAddresses() {
        XCTAssertNil(Address.find("Let us meet tomorrow and plan the week"))
        XCTAssertNil(Address.find("12"))
        XCTAssertNil(Address.find("Norrköping"))
        XCTAssertNil(Address.find("kl 14:00"))
        XCTAssertNil(Address.find(String(repeating: "Storgatan 5 ", count: 30)))
    }
    func testMapURL() {
        XCTAssertEqual(Address.mapURL("Storgatan 5, Norrköping")?.absoluteString,
                       "https://maps.apple.com/?q=Storgatan%205%2C%20Norrk%C3%B6ping")
    }
}

final class ParcelTests: XCTestCase {
    func testForms() {
        XCTAssertEqual(Parcel.find("1z999aa10123456784")?.carrier, "UPS")
        XCTAssertEqual(Parcel.find("RR123456785SE")?.carrier, "PostNord")
        XCTAssertEqual(Parcel.find("123456789012345678")?.carrier, "PostNord")
        XCTAssertEqual(Parcel.find("00 3737 1234 5678 9012")?.number, "00373712345678901 2".replacingOccurrences(of: " ", with: ""))
        XCTAssertEqual(Parcel.find("JVGL0123456789")?.carrier, "DHL")
        XCTAssertEqual(Parcel.find("JJD0099999999")?.url.absoluteString,
                       "https://www.dhl.com/se-en/home/tracking.html?tracking-id=JJD0099999999")
    }
    func testNotParcels() {
        XCTAssertNil(Parcel.find("0701234567"))
        XCTAssertNil(Parcel.find("+46 70 123 45 67"))
        XCTAssertNil(Parcel.find("ORD-12345678"))
        XCTAssertNil(Parcel.find("hello"))
        XCTAssertNil(Parcel.find("12345678901234567"))
    }
}

final class MailAddressTests: XCTestCase {
    func testFinds() {
        XCTAssertEqual(MailAddress.find("Karin Berg <karin@example.se>"), "karin@example.se")
        XCTAssertEqual(MailAddress.find("write to info@example.com."), "info@example.com")
        XCTAssertEqual(MailAddress.find("mailto:Info@Example.com"), "info@example.com")
    }
    func testNil() {
        XCTAssertNil(MailAddress.find("a@example.se and b@example.se"))
        XCTAssertNil(MailAddress.find("no address here"))
        XCTAssertNil(MailAddress.find("x@example.se " + String(repeating: "a", count: 120)))
    }
    func testURL() {
        XCTAssertEqual(MailAddress.newMailURL("karin@example.se")?.absoluteString, "mailto:karin@example.se")
    }
}
