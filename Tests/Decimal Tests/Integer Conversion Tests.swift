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

    @Test func `a Format32 holds exactly the integers of seven digits and trailing zeros`() throws {
        func text(_ value: some BinaryInteger) -> Decimal.Format32? { Decimal.Format32(exactly: value) }
        let largest: UInt128 = 9_999_999 * power(31)
        #expect(try text(largest) == Decimal.Format32.text([UInt8]("9999999E31".utf8)))
        #expect(try text(-Int128(largest)) == Decimal.Format32.text([UInt8]("-9999999E31".utf8)))
        #expect(try text(power(38)) == Decimal.Format32.text([UInt8]("1E38".utf8)))
        #expect(try text(-9_999_999 as Int64) == Decimal.Format32.text([UInt8]("-9999999".utf8)))
        #expect(text(10_000_001) == nil && text(-10_000_001) == nil && text(largest + 1) == nil && text(UInt128.max) == nil && text(Int64.min) == nil)
    }

    @Test func `a Format64 holds exactly the integers of sixteen digits and trailing zeros`() throws {
        func text(_ value: some BinaryInteger) -> Decimal.Format64? { Decimal.Format64(exactly: value) }
        let largest: UInt128 = 9_999_999_999_999_999 * power(22)
        #expect(try text(largest) == Decimal.Format64.text([UInt8]("9999999999999999E22".utf8)))
        #expect(try text(-Int128(largest)) == Decimal.Format64.text([UInt8]("-9999999999999999E22".utf8)))
        #expect(try text(power(38)) == Decimal.Format64.text([UInt8]("1E38".utf8)))
        #expect(try text(10_000_000_000_000_000_000 as UInt64) == Decimal.Format64.text([UInt8]("1E19".utf8)))
        #expect(text(10_000_000_000_000_001 as Int64) == nil && text(-10_000_000_000_000_001 as Int64) == nil && text(largest + 1) == nil && text(UInt64.max) == nil)
    }

    @Test func `a Format128 holds exactly the integers of 34 digits and trailing zeros`() throws {
        func text(_ value: some BinaryInteger) -> Decimal.Format128? { Decimal.Format128(exactly: value) }
        let largest: UInt128 = 9_999_999_999_999_999_999_999_999_999_999_999 * power(4)
        #expect(try text(largest) == Decimal.Format128.text([UInt8]("9999999999999999999999999999999999E4".utf8)))
        #expect(try text(-Int128(largest)) == Decimal.Format128.text([UInt8]("-9999999999999999999999999999999999E4".utf8)))
        #expect(try text(power(38)) == Decimal.Format128.text([UInt8]("1E38".utf8)))
        #expect(try text(UInt64.max) == Decimal.Format128.text([UInt8]("18446744073709551615".utf8)))
        #expect(try text(Int64.min) == Decimal.Format128.text([UInt8]("-9223372036854775808".utf8)))
        #expect(text(power(34) + 1) == nil && text(-Int128(power(34)) - 1) == nil && text(largest + 1) == nil && text(UInt128.max) == nil && text(Int128.min) == nil)
    }

    @Test func `an integer above the greatest exponent is not held`() {
        func exponent(_ value: UInt128) -> Decimal.Exponent? {
            Decimal.Coefficient.exact(value, to: UInt64.self, precision: .format32, greatest: 2)?.exponent
        }
        #expect(exponent(999_999_900) == 2 && exponent(1_000_000_000) == nil)
    }

    private func power(_ exponent: Int) -> UInt128 {
        (0..<exponent).reduce(1) { value, _ in value * 10 }
    }
}
