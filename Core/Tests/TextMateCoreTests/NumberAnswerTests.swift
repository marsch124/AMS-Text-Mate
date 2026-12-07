import XCTest
@testable import TextMateCore

final class LineSumTests: XCTestCase {
    func testSum() {
        let r = LineSum.answer("Milk 12,50 kr\n- Bread: 30\n• 1 200 SEK\n$5.5")
        XCTAssertEqual(r?.shown, "Sum 1 248\nAverage 312\n4 numbers")
        XCTAssertEqual(r?.copy, "1248")
        XCTAssertEqual(LineSum.answer("1 200,50\n34")?.shown, "Sum 1 234.5\nAverage 617.25\n2 numbers")
        XCTAssertEqual(LineSum.answer("1,299.00\n\n1\n")?.copy, "1300")
    }
    func testNil() {
        XCTAssertNil(LineSum.answer("12"))
        XCTAssertNil(LineSum.answer("12\nhello"))
        XCTAssertNil(LineSum.answer("A4 paper\n12"))
        XCTAssertNil(LineSum.answer("14:00\n12"))
        XCTAssertNil(LineSum.answer("2026-12-07\n12"))
        XCTAssertNil(LineSum.answer("3 and 4\n12"))
    }
}

final class PercentTests: XCTestCase {
    func testForms() {
        XCTAssertEqual(Percent.answer("15% of 240")?.shown, "= 36")
        XCTAssertEqual(Percent.answer("15 % av 240")?.copy, "36")
        XCTAssertEqual(Percent.answer("15 percent of 240")?.copy, "36")
        XCTAssertEqual(Percent.answer("15 procent av 240")?.copy, "36")
        XCTAssertEqual(Percent.answer("240 + 25%")?.copy, "300")
        XCTAssertEqual(Percent.answer("240 - 15%")?.copy, "204")
        XCTAssertEqual(Percent.answer("12,5% av 1 200")?.copy, "150")
    }
    func testNil() {
        XCTAssertNil(Percent.answer("15%"))
        XCTAssertNil(Percent.answer("hello 15% of 240"))
        XCTAssertNil(Percent.answer("36 is what % of 240"))
    }
}

final class VatTests: XCTestCase {
    func testForms() {
        XCTAssertEqual(Vat.answer("1 250 kr")?.shown, "excl. VAT 1 000 kr\nincl. VAT 1 562.5 kr")
        XCTAssertEqual(Vat.answer("1250:-")?.copy, Vat.answer("1 250 kr")?.copy)
        XCTAssertEqual(Vat.answer("SEK 1 250,00")?.shown, Vat.answer("1250 kronor")?.shown)
        XCTAssertEqual(Vat.answer("1.250,50 kr.")?.shown, "excl. VAT 1 000.4 kr\nincl. VAT 1 563.13 kr")
    }
    func testNil() {
        XCTAssertNil(Vat.answer("1250"))
        XCTAssertNil(Vat.answer("100 €"))
        XCTAssertNil(Vat.answer("100 USD"))
        XCTAssertNil(Vat.answer("about 100 kr"))
    }
}

final class TextCountTests: XCTestCase {
    func testCount() {
        XCTAssertEqual(TextCount.answer("one two three four five"), "5 words · 19 letters")
        XCTAssertEqual(TextCount.answer("é 😀 a\nb\tc"), "5 words · 5 letters")
        XCTAssertNil(TextCount.answer("only four words here"))
        XCTAssertNil(TextCount.answer(""))
    }
}

final class TidyTests: XCTestCase {
    func testJoin() {
        let real: (String) -> Bool = { ["example", "cooperate"].contains($0) }
        XCTAssertEqual(Tidy.clean("This is an exam-\nple of  text\nfrom a PDF.\n\nNext   paragraph.", isWord: real), "This is an example of text from a PDF.\n\nNext paragraph.")
        XCTAssertEqual(Tidy.clean("A well-\nknown name", isWord: real), "A well-known name")          // not a word without its hyphen: it stays
        XCTAssertEqual(Tidy.clean("An exam-\nple"), "An exam-ple")                                    // no spelling check: nothing is taken away
        XCTAssertNil(Tidy.clean("def f(x):\n    return x + 1\n    # more comment here"))             // indented: code stays as it is
        XCTAssertNil(Tidy.clean("a\tb c d\ne\tf g h"))                                               // a table stays as it is
        XCTAssertEqual(Tidy.clean("Price 5\u{00A0}000 kr\nper month"), "Price 5\u{00A0}000 kr per month")   // a hard space stays
        XCTAssertEqual(Tidy.clean("A well-\nKnown name"), "A well- Known name")
        XCTAssertEqual(Tidy.clean("Shopping list\nfor today:\n- milk\n- eggs\n1. one\n2) two"), "Shopping list for today:\n- milk\n- eggs\n1. one\n2) two")
        XCTAssertEqual(Tidy.clean("  spaced   out  "), "spaced out")
    }
    func testNil() {
        XCTAssertNil(Tidy.clean("One clean line."))
        XCTAssertNil(Tidy.clean("Para one.\n\nPara two."))
    }
}
