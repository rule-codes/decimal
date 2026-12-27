import Decimal
import Testing

@Suite struct `Decimal.Format Tests` {

    @Test func `an exact division leaves a zero with the sign of the dividend`() {
        #expect(Decimal.Format32(-10).truncatingRemainder(dividingBy: 5).sign == .minus && Decimal.Format32(-10).truncatingRemainder(dividingBy: 5) == 0)
        #expect(Decimal.Format64(-10).truncatingRemainder(dividingBy: 5).sign == .minus && Decimal.Format64(-10).truncatingRemainder(dividingBy: 5) == 0)
        #expect(Decimal.Format128(-10).truncatingRemainder(dividingBy: 5).sign == .minus && Decimal.Format128(-10).truncatingRemainder(dividingBy: 5) == 0)
    }

    @Test func `an unsigned integer with trailing zeros converts without a loss`() {
        #expect(Decimal.Format32(4_000_000_000 as UInt32).flatMap { UInt32(exactly: $0) } == 4_000_000_000)
        #expect(Decimal.Format32(12 as UInt32).flatMap { UInt32(exactly: $0) } == 12)
        #expect(Decimal.Format64(18_000_000_000_000_000_000 as UInt64).flatMap { UInt64(exactly: $0) } == 18_000_000_000_000_000_000)
        #expect(Decimal.Format64(12 as UInt64).flatMap { UInt64(exactly: $0) } == 12)
    }

    @Test func `values with other exponents and signs add up in either order`() throws {
        let large = try #require(Decimal.Format128.encode(sign: .plus, exponent: 3, coefficient: 2))
        let small = try #require(Decimal.Format128.encode(sign: .minus, exponent: 0, coefficient: 5))
        let most = try #require(Decimal.Format128.encode(sign: .minus, exponent: 0, coefficient: 7_000))
        #expect(large + small == 1_995 && small + large == 1_995)
        #expect(large + most == -5_000 && most + large == -5_000)
        #expect(large - small == 2_005 && large.negated + small == -2_005 && small + large.negated == -2_005)
        let same = try #require(Decimal.Format128.encode(sign: .minus, exponent: 0, coefficient: 2_000))
        #expect((large + same).isZero && (same + large).isZero)
    }

    @Test func `zero divided by a number is zero, and a number divided by zero is infinite`() {
        #expect(Decimal.Format128(0).operation.divide(-3) == Decimal.Outcome(value: .zero(sign: .minus), status: .none))
        #expect((Decimal.Format128(0) / -3).sign == .minus)
        #expect(Decimal.Format128(0).operation.divide(0).status == .invalid && (Decimal.Format128(0) / 0).isNaN)
        #expect(Decimal.Format128(-3).operation.divide(0) == Decimal.Outcome(value: .infinity(sign: .minus), status: .divide))
    }
}
