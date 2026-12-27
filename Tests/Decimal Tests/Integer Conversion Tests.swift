import Testing

@testable import Decimal

@Suite struct `Integer Conversion Tests` {

    @Test func `a decimal that is an integer in range converts`() throws {
        for (text, value) in [("0", 0), ("0E5", 0), ("-0", 0), ("1200E-2", 12), ("-1200E-2", -12), ("12E2", 1_200), ("-12E2", -1_200), ("2E9", 2_000_000_000)] as [(String, Int32)] {
            let bytes = [UInt8](text.utf8)
            #expect(try Int32(exactly: Decimal.Format32.text(bytes)) == value)
            #expect(try UInt32(exactly: Decimal.Format32.text(bytes)) == UInt32(exactly: value))
            #expect(try Int64(exactly: Decimal.Format64.text(bytes)) == Int64(value))
            #expect(try UInt64(exactly: Decimal.Format64.text(bytes)) == UInt64(exactly: value))
            #expect(try Int64(exactly: Decimal.Format128.text(bytes)) == Int64(value))
            #expect(try UInt64(exactly: Decimal.Format128.text(bytes)) == UInt64(exactly: value))
        }
    }

    @Test func `a decimal that is no integer or out of range does not convert`() throws {
        for text in ["1E-1", "12.5", "-1E-90", "1E90", "-1E90", "NaN", "Infinity", "-Infinity"] {
            let bytes = [UInt8](text.utf8)
            #expect(try Int32(exactly: Decimal.Format32.text(bytes)) == nil)
            #expect(try UInt32(exactly: Decimal.Format32.text(bytes)) == nil)
            #expect(try Int64(exactly: Decimal.Format64.text(bytes)) == nil)
            #expect(try UInt64(exactly: Decimal.Format64.text(bytes)) == nil)
            #expect(try Int64(exactly: Decimal.Format128.text(bytes)) == nil)
            #expect(try UInt64(exactly: Decimal.Format128.text(bytes)) == nil)
        }
    }

    @Test func `the limits of an integer convert and the next integer does not`() throws {
        func signed(_ text: String) throws -> Int64? { try Int64(exactly: Decimal.Format128.text([UInt8](text.utf8))) }
        func unsigned(_ text: String) throws -> UInt64? { try UInt64(exactly: Decimal.Format128.text([UInt8](text.utf8))) }
        #expect(try signed("9223372036854775807") == .max && signed("9223372036854775808") == nil)
        #expect(try signed("-9223372036854775808") == .min && signed("-9223372036854775809") == nil)
        #expect(try unsigned("18446744073709551615") == .max && unsigned("18446744073709551616") == nil)
    }
}
