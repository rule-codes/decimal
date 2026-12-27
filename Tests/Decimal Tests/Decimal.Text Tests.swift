import Testing

@testable import Decimal

@Suite struct `Decimal.Text Tests` {

    static let forms: [(text: String, plain: String, scientific: String, engineering: String)] = [
        ("0", "0", "0", "0"),
        ("-0", "-0", "-0", "-0"),
        ("NaN", "NaN", "NaN", "NaN"),
        ("-NaN", "-NaN", "-NaN", "-NaN"),
        ("Infinity", "Infinity", "Infinity", "Infinity"),
        ("-inf", "-Infinity", "-Infinity", "-Infinity"),
        ("5", "5", "5E+0", "5"),
        ("-12.5", "-12.5", "-1.25E+1", "-12.5"),
        ("125", "125", "1.25E+2", "125"),
        ("1250", "1250", "1.250E+3", "1.250E+3"),
        ("5E3", "5000", "5E+3", "5E+3"),
        ("5E4", "50000", "5E+4", "50E+3"),
        ("5E5", "500000", "5E+5", "500E+3"),
        ("12E4", "120000", "1.2E+5", "120E+3"),
        ("0.5", "0.5", "5E-1", "500E-3"),
        ("0.05", "0.05", "5E-2", "50E-3"),
        ("0.00125", "0.00125", "1.25E-3", "1.25E-3"),
        ("1E-12", "0.000000000001", "1E-12", "1E-12"),
        ("1E12", "1000000000000", "1E+12", "1E+12"),
    ]

    @Test func `each notation writes its exact text after what is there`() throws {
        for form in Self.forms {
            let bytes = [UInt8](form.text.utf8)
            for (notation, text) in [(Decimal.Notation.plain, form.plain), (.scientific, form.scientific), (.engineering, form.engineering)] {
                var buffer = [UInt8]("<".utf8)
                try Decimal.Format32.text(bytes).text.render(appending: &buffer, notation: notation)
                try Decimal.Format64.text(bytes).text.render(appending: &buffer, notation: notation)
                try Decimal.Format128.text(bytes).text.render(appending: &buffer, notation: notation)
                #expect(String(decoding: buffer, as: UTF8.self) == "<" + text + text + text)
            }
        }
    }

    @Test func `text that is no number names the byte that is wrong`() {
        let cases: [(String, Decimal.Error)] = [
            ("", .empty), ("-", .syntax(offset: 1)), (".", .syntax(offset: 1)), ("x", .syntax(offset: 0)), ("--1", .syntax(offset: 1)),
            ("1..2", .syntax(offset: 2)), ("1.2.3", .syntax(offset: 3)), ("1x", .syntax(offset: 1)), ("1/", .syntax(offset: 1)), ("1:", .syntax(offset: 1)),
            ("1E", .syntax(offset: 2)), ("1E+", .syntax(offset: 3)), ("1e-x", .syntax(offset: 3)), ("1E5x", .syntax(offset: 3)),
            ("NaNx", .syntax(offset: 3)), ("na", .syntax(offset: 0)), ("infx", .syntax(offset: 0)), ("-infinit", .syntax(offset: 1)), ("infinityx", .syntax(offset: 0)),
            ("1E99999999999", .high), ("1E-99999999999", .low), ("0E99999999999", .high),
        ]
        for (text, error) in cases {
            let bytes = [UInt8](text.utf8)
            #expect(throws: error, "\(text)") { try Decimal.Format32.text(bytes) }
            #expect(throws: error, "\(text)") { try Decimal.Format64.text(bytes) }
            #expect(throws: error, "\(text)") { try Decimal.Format128.text(bytes) }
        }
    }

    @Test func `a number reads in each of its spellings`() throws {
        for (text, integer) in [("+7", 7), ("7.", 7), ("07", 7), ("0.7e1", 7), ("70E-1", 7), ("700e-02", 7), (".7E+1", 7)] as [(String, Int32)] {
            #expect(try Int32(exactly: Decimal.Format32.text([UInt8](text.utf8))) == integer)
        }
        for text in ["INFINITY", "infinity", "Inf", "+iNf"] {
            #expect(try Decimal.Format64.text([UInt8](text.utf8)) == .infinity)
        }
    }

    @Test func `a coefficient with more digits than it holds rounds once`() throws {
        #expect(try Decimal.Format32.text([UInt8]("4294967295".utf8)) == Decimal.Format32.encode(sign: .plus, exponent: 3, coefficient: 4_294_967))
        #expect(try Decimal.Format32.text([UInt8]("4294967296000".utf8)) == Decimal.Format32.encode(sign: .plus, exponent: 6, coefficient: 4_294_967))
        #expect(try Decimal.Format32.text([UInt8]("0.99999995".utf8)) == 1)
        #expect(try Decimal.Format32.text([UInt8]("1.0000005000000000000".utf8)) == 1)
        #expect(try Decimal.Format32.text([UInt8]("1.0000005000000000001".utf8)) == Decimal.Format32.encode(sign: .plus, exponent: -6, coefficient: 1_000_001))
        #expect(try Decimal.Format64.text([UInt8]("18446744073709551615".utf8)) == Decimal.Format64.encode(sign: .plus, exponent: 4, coefficient: 1_844_674_407_370_955))
        let nines = [UInt8](String(repeating: "9", count: 60).utf8)
        #expect(try Decimal.Format128.text(nines) == Decimal.Format128.encode(sign: .plus, exponent: 60, coefficient: 1))
    }
}
