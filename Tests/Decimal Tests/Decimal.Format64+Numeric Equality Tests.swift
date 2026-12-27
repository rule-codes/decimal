import Testing

@testable import Decimal

extension `Decimal.Format64 Tests` {
    @Suite struct `Numeric Equality` {
        @Test func `members of one cohort are equal and hash alike`() throws {
            let one = try #require(Decimal.Format64.encode(sign: .plus, exponent: Decimal.Exponent(0), coefficient: 1))
            let onePointZeroZero = try #require(Decimal.Format64.encode(sign: .plus, exponent: Decimal.Exponent(-2), coefficient: 100))
            #expect(one.bits != onePointZeroZero.bits)
            #expect(one == onePointZeroZero)
            #expect(one.hashValue == onePointZeroZero.hashValue)
        }

        @Test func `different values are unequal`() throws {
            let one = try #require(Decimal.Format64.encode(sign: .plus, exponent: Decimal.Exponent(0), coefficient: 1))
            let ten = try #require(Decimal.Format64.encode(sign: .plus, exponent: Decimal.Exponent(1), coefficient: 1))
            let minusOne = try #require(Decimal.Format64.encode(sign: .minus, exponent: Decimal.Exponent(0), coefficient: 1))
            #expect(one != ten)
            #expect(one != minusOne)
        }

        @Test func `zeros of either sign and any exponent are equal`() throws {
            let zero = Decimal.Format64.zero()
            let negativeZero = Decimal.Format64.zero(sign: .minus)
            let scaledZero = try #require(Decimal.Format64.encode(sign: .plus, exponent: Decimal.Exponent(5), coefficient: 0))
            #expect(zero == negativeZero)
            #expect(zero == scaledZero)
            #expect(zero.hashValue == negativeZero.hashValue)
        }

        @Test func `NaN is unequal to everything, itself included`() {
            let value = Decimal.Format64.nan()
            let same = value
            #expect(value != same)
            #expect(Decimal.Format64.nan() != Decimal.Format64.zero())
        }

        @Test func `infinities are equal only with the same sign`() {
            #expect(Decimal.Format64.infinity() == Decimal.Format64.infinity())
            #expect(Decimal.Format64.infinity() != Decimal.Format64.infinity(sign: .minus))
        }
    }
}
