import Testing

@testable import Decimal

extension `Decimal.Format32 Tests` {
    @Suite struct `Decimal32 quantum exponents respect encoding bounds` {
    }
}

extension `Decimal.Format32 Tests`.`Decimal32 quantum exponents respect encoding bounds` {
    @Suite struct `No Decimal32 exponent bounds unit cases are defined` {}

    @Suite struct `Decimal32 quantum exponent limits govern normalization and round trips` {}

    @Suite struct `No Decimal32 exponent bounds integration cases are defined` {}
}

extension `Decimal.Format32 Tests`.`Decimal32 quantum exponents respect encoding bounds`.`Decimal32 quantum exponent limits govern normalization and round trips` {

    @Test func `Published exponent limits match the quantum encoding bounds`() {
        #expect(Decimal.Format32.exponent.max == Decimal.Exponent(90))
        #expect(Decimal.Format32.exponent.min == Decimal.Exponent(-101))
        #expect(Decimal.Exponent.Format32.scientific.max == Decimal.Exponent(96))
        #expect(Decimal.Exponent.Format32.scientific.min == Decimal.Exponent(-95))
    }

    @Test func `Decimal32 values round trip at the maximum quantum exponent`() throws {
        let exponent = Decimal.Exponent(90)
        let coefficient: UInt32 = 1234
        let encoded = try #require(
            Decimal.Format32.encode(
                sign: .plus,
                exponent: exponent,
                coefficient: coefficient
            )
        )

        #expect(encoded.quantum == exponent)
        #expect(exponent <= Decimal.Format32.exponent.max)
        #expect(Decimal.Exponent(91) > Decimal.Format32.exponent.max)
    }
}
