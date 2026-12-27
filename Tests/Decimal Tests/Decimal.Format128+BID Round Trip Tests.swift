import Testing

@testable import Decimal

enum `Decimal.Format128 Tests` {}

extension `Decimal.Format128 Tests` {
    @Suite struct `Decimal128 BID encoding preserves finite coefficients` {
    }
}

extension `Decimal.Format128 Tests`.`Decimal128 BID encoding preserves finite coefficients` {
    @Suite struct `No Decimal128 BID encoding unit cases are defined` {}

    @Suite struct `Decimal128 BID round trips preserve coefficients across encoding forms` {}

    @Suite struct `No Decimal128 BID encoding integration cases are defined` {}
}

extension `Decimal.Format128 Tests`.`Decimal128 BID encoding preserves finite coefficients`.`Decimal128 BID round trips preserve coefficients across encoding forms` {

    @Test func `Finite form two encodings preserve their coefficient and classify as zero, being above the maximum`() {
        let biasedExponent: UInt64 = 6276
        let g0g1: UInt64 = 0b11 << 61
        let g2: UInt64 = 0b1 << 60
        let coeffHighMasked: UInt64 = 0x1
        let high = g0g1 | g2 | (biasedExponent << 46) | coeffHighMasked
        let low: UInt64 = 0x1234_5678_9ABC_DEF0

        let value = Decimal.Format128(high: high, low: low)
        let expectedCoefficient =
            (UInt128(coeffHighMasked | (UInt64(8) << 46)) << 64) | UInt128(low)

        #expect(expectedCoefficient > Decimal.Format128.coefficientMax())
        #expect(value.classification == .zero)
        #expect(!value.test.infinite)
        #expect(!value.test.nan)
        #expect(value.quantum == Decimal.Exponent(100))
        #expect(value.coefficient == expectedCoefficient)
    }

    @Test func `Decimal coefficients round trip across BID encoding forms`() throws {
        let exponent = Decimal.Exponent(100)
        let coefficients: [UInt128] = [
            UInt128(123_456),
            Decimal.Format128.coefficientMax(),
        ]

        for coefficient in coefficients {
            let encoded = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: exponent,
                    coefficient: coefficient
                )
            )
            #expect(encoded.quantum == exponent)
            #expect(encoded.coefficient == coefficient)
        }
    }
}
