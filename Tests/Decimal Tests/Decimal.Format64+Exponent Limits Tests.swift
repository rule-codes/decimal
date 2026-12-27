import Testing

@testable import Decimal

extension `Decimal.Format64 Tests` {
    @Suite struct `Decimal64 quantum exponents respect encoding bounds` {
    }
}

extension `Decimal.Format64 Tests`.`Decimal64 quantum exponents respect encoding bounds` {
    @Suite struct `No Decimal64 exponent bounds unit cases are defined` {}

    @Suite struct `Decimal64 quantum exponent limits govern normalization and round trips` {}

    @Suite struct `No Decimal64 exponent bounds integration cases are defined` {}
}

extension `Decimal.Format64 Tests`.`Decimal64 quantum exponents respect encoding bounds`.`Decimal64 quantum exponent limits govern normalization and round trips` {

    @Test func `Published exponent limits match the quantum encoding bounds`() {
        #expect(Decimal.Format64.exponent.max == Decimal.Exponent(369))
        #expect(Decimal.Format64.exponent.min == Decimal.Exponent(-398))
        #expect(Decimal.Exponent.Format64.scientific.max == Decimal.Exponent(384))
        #expect(Decimal.Exponent.Format64.scientific.min == Decimal.Exponent(-383))
    }

    @Test func `Decimal64 normalization stops at the maximum quantum exponent`() {
        let coefficient: UInt64 = 10_000_000_000_000_000_000
        let exponent = Decimal.Exponent(365)

        let (normalizedCoefficient, normalizedExponent) = Decimal.Format64.normalize(
            coefficient: coefficient,
            exponent: exponent
        )

        #expect(normalizedExponent == Decimal.Exponent(369))
        #expect(normalizedCoefficient == 1_000_000_000_000_000)
    }
}

extension `Decimal.Format64 Tests`.`Decimal64 quantum exponents respect encoding bounds`.`Decimal64 quantum exponent limits govern normalization and round trips` {

    @Test func `an exponent above the greatest one is taken up by the coefficient while the precision holds`() throws {
        func read(_ text: String) throws -> Decimal.Format64 {
            try Decimal.Format64.text([UInt8](text.utf8))
        }
        let top = try read("1E369")
        let fits = try read("1E15")
        let over = try read("1E16")
        let overflow = Decimal.Outcome(value: Decimal.Format64.infinity, status: [.overflow, .inexact])

        for outcome in [top.operation.multiply(fits), top.operation.fuse(fits, 0), try read("1").operation.divide(read("1E-384"))] {
            #expect(try outcome.status == .none && outcome.value == (read("1E384")))
            #expect(outcome.value.quantum == 369)
        }
        #expect(top.operation.multiply(over) == overflow)
        #expect(top.operation.fuse(over, 0) == overflow)
        #expect(try top.operation.divide(read("1E-16")) == overflow)

        #expect(try top.operation.fuse(fits, top).value == (read("1000000000000001E369")))
        #expect(try read("9999999999999998E369").operation.add(top).value == .greatestFiniteMagnitude)
        #expect(try read("9999999999999999E369").operation.add(top) == overflow)

        var narrow = Decimal.Context.format64
        narrow.exponent.max = 0
        let padded = try read("1E15").operation.add(read("1E15"), context: narrow)
        #expect(try padded.status == .none && padded.value == (read("2E15")) && padded.value.quantum == 0)
        #expect(try read("1E16").operation.add(read("1E16"), context: narrow) == overflow)

        #expect(try read("1E384").quantum == 369 && read("-1E384").quantum == 369)
        #expect(throws: Decimal.Error.high) { _ = try read("1E385") }
    }
}
