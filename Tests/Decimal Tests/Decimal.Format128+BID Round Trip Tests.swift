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

    @Test(arguments: [-6_176, 100, 2_100, 6_111])
    func `Finite form two encodings preserve their exponent and coefficient and classify as zero, being above the maximum`(exponent: Int) {
        let top: UInt64 = 0x0000_4000_0000_0001
        let high = 0b11 << 61 | UInt64(exponent + 6_176) << 47 | top
        let low: UInt64 = 0x1234_5678_9ABC_DEF0

        let value = Decimal.Format128(high: high, low: low)
        let expectedCoefficient = (UInt128(top | 0b1000 << 46) << 64) | UInt128(low)

        #expect(expectedCoefficient > Decimal.Format128.coefficientMax())
        #expect(value.classification == .zero)
        #expect(!value.test.infinite)
        #expect(!value.test.nan)
        #expect(value.quantum == Decimal.Exponent(clamping: exponent))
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
