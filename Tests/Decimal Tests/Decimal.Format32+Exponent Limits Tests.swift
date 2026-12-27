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

extension `Decimal.Format32 Tests`.`Decimal32 quantum exponents respect encoding bounds`.`Decimal32 quantum exponent limits govern normalization and round trips` {

    @Test func `an exponent above the greatest one is taken up by the coefficient while the precision holds`() throws {
        func read(_ text: String) throws -> Decimal.Format32 {
            try Decimal.Format32.text([UInt8](text.utf8))
        }
        let top = try read("1E90")
        let fits = try read("1E6")
        let over = try read("1E7")
        let overflow = Decimal.Outcome(value: Decimal.Format32.infinity, status: [.overflow, .inexact])

        for outcome in [top.operation.multiply(fits), top.operation.fuse(fits, 0), try read("1").operation.divide(read("1E-96"))] {
            #expect(try outcome.status == .none && outcome.value == (read("1E96")))
            #expect(outcome.value.quantum == 90)
        }
        #expect(top.operation.multiply(over) == overflow)
        #expect(top.operation.fuse(over, 0) == overflow)
        #expect(try top.operation.divide(read("1E-7")) == overflow)

        #expect(try top.operation.fuse(fits, top).value == (read("1000001E90")))
        #expect(try read("9999998E90").operation.add(top).value == .greatestFiniteMagnitude)
        #expect(try read("9999999E90").operation.add(top) == overflow)

        var narrow = Decimal.Context.format32
        narrow.exponent.max = 0
        let padded = try read("1E6").operation.add(read("1E6"), context: narrow)
        #expect(try padded.status == .none && padded.value == (read("2E6")) && padded.value.quantum == 0)
        #expect(try read("1E7").operation.add(read("1E7"), context: narrow) == overflow)

        #expect(try read("1E96").quantum == 90 && read("-1E96").quantum == 90)
        #expect(throws: Decimal.Error.high) { _ = try read("1E97") }
    }
}
