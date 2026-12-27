import Testing

@testable import Decimal

extension `Decimal.Format128 Tests` {
    @Suite struct `Decimal128 quantum exponents respect encoding bounds` {
    }
}

extension `Decimal.Format128 Tests`.`Decimal128 quantum exponents respect encoding bounds` {
    @Suite struct `No Decimal128 exponent bounds unit cases are defined` {}

    @Suite struct `Decimal128 quantum exponent limits govern normalization and round trips` {}

    @Suite struct `No Decimal128 exponent bounds integration cases are defined` {}
}

extension `Decimal.Format128 Tests`.`Decimal128 quantum exponents respect encoding bounds`.`Decimal128 quantum exponent limits govern normalization and round trips` {

    @Test func `Published exponent limits match the quantum encoding bounds`() {
        #expect(Decimal.Format128.exponent.max == Decimal.Exponent(6111))
        #expect(Decimal.Format128.exponent.min == Decimal.Exponent(-6176))
        #expect(Decimal.Exponent.Format128.scientific.max == Decimal.Exponent(6144))
        #expect(Decimal.Exponent.Format128.scientific.min == Decimal.Exponent(-6143))
    }

    @Test func `The quantum maximum excludes exponents within the wider scientific range`() {
        #expect(Decimal.Exponent(6111) <= Decimal.Format128.exponent.max)
        #expect(Decimal.Exponent(6120) > Decimal.Format128.exponent.max)
    }
}

extension `Decimal.Format128 Tests`.`Decimal128 quantum exponents respect encoding bounds`.`Decimal128 quantum exponent limits govern normalization and round trips` {

    @Test func `an exponent above the greatest one is taken up by the coefficient while the precision holds`() throws {
        func read(_ text: String) throws -> Decimal.Format128 {
            try Decimal.Format128.text([UInt8](text.utf8))
        }
        let top = try read("1E6111")
        let fits = try read("1E33")
        let over = try read("1E34")
        let overflow = Decimal.Outcome(value: Decimal.Format128.infinity, status: [.overflow, .inexact])

        for outcome in [top.operation.multiply(fits), top.operation.fuse(fits, 0), try read("1").operation.divide(read("1E-6144"))] {
            #expect(try outcome.status == .none && outcome.value == (read("1E6144")))
            #expect(outcome.value.quantum == 6111)
        }
        #expect(top.operation.multiply(over) == overflow)
        #expect(top.operation.fuse(over, 0) == overflow)
        #expect(try top.operation.divide(read("1E-34")) == overflow)

        #expect(try top.operation.fuse(fits, top).value == (read("1000000000000000000000000000000001E6111")))
        #expect(try read("9999999999999999999999999999999998E6111").operation.add(top).value == .greatestFiniteMagnitude)
        #expect(try read("9999999999999999999999999999999999E6111").operation.add(top) == overflow)

        var narrow = Decimal.Context.format128
        narrow.exponent.max = 0
        let padded = try read("1E33").operation.add(read("1E33"), context: narrow)
        #expect(try padded.status == .none && padded.value == (read("2E33")) && padded.value.quantum == 0)
        #expect(try read("1E34").operation.add(read("1E34"), context: narrow) == overflow)

        #expect(try read("1E6144").quantum == 6111 && read("-1E6144").quantum == 6111)
        #expect(throws: Decimal.Error.high) { _ = try read("1E6145") }
    }
}
