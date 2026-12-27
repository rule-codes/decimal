import Testing

@testable import Decimal

@Suite struct `Decimal.Context Tests` {

    @Test func `a precision has from 1 to 34 digits`() {
        #expect([-1, 0, 1, 34, 35, .max].map { Decimal.Precision(rawValue: $0)?.rawValue } == [nil, nil, 1, 34, nil, nil])
        #expect([Decimal.Precision.format32, .format64, .format128].map(\.rawValue) == [7, 16, 34])
    }

    @Test func `a context wider than the format gives what the format holds`() throws {
        let text = [UInt8]("1.2345678901234567890123456789012345678".utf8)
        #expect(try Decimal.Format32.text(text, context: .format128) == Decimal.Format32.text(text))
        #expect(try Decimal.Format64.text(text, context: .format128) == Decimal.Format64.text(text))
        #expect(throws: Decimal.Error.high) { try Decimal.Format32.text([UInt8]("1E120".utf8), context: .format128) }
        #expect(throws: Decimal.Error.low) { try Decimal.Format64.text([UInt8]("1E-420".utf8), context: .format128) }

        let third32 = try #require(Decimal.Format32.encode(sign: .plus, exponent: -7, coefficient: 3_333_333))
        let third64 = try #require(Decimal.Format64.encode(sign: .plus, exponent: -16, coefficient: 3_333_333_333_333_333))
        #expect(third32.operation.multiply(third32, context: .format128) == third32.operation.multiply(third32))
        #expect(third64.operation.multiply(third64, context: .format128) == third64.operation.multiply(third64))
    }

    @Test func `a context narrower than the format limits the result`() throws {
        var context = Decimal.Context.format64
        context.precision = try #require(Decimal.Precision(rawValue: 3))
        context.exponent = Decimal.Exponent.Bounds(min: -2, max: 2)
        #expect(try Decimal.Format64.text([UInt8]("9.996".utf8), context: context) == 10)
        #expect(try Decimal.Format64.text([UInt8]("1E3".utf8), context: context).quantum == 2)
        #expect(throws: Decimal.Error.high) { try Decimal.Format64.text([UInt8]("1E5".utf8), context: context) }
        #expect(throws: Decimal.Error.low) { try Decimal.Format64.text([UInt8]("1E-3".utf8), context: context) }
        #expect(try Decimal.Format64.text([UInt8]("1E2".utf8), context: context) == 100)
        #expect(try Decimal.Format64.text([UInt8]("1E-2".utf8), context: context).quantum == -2)
        #expect(Decimal.Format64(999).operation.multiply(1_000, context: context) == Decimal.Outcome(value: .infinity, status: [.overflow, .inexact]))
    }

    @Test func `bounds outside the format end at its limits`() {
        var context = Decimal.Context.format64
        context.exponent = Decimal.Exponent.Bounds(min: 1_000, max: 2_000)
        #expect(context.held(to: .format64).exponent == Decimal.Exponent.Bounds(min: 369, max: 369))
        context.exponent = Decimal.Exponent.Bounds(min: -2_000, max: -1_000)
        #expect(context.held(to: .format64).exponent == Decimal.Exponent.Bounds(min: -398, max: -398))
        #expect(Decimal.Context.format128.held(to: .format32) == .format32)
        #expect(Decimal.Context.format32.held(to: .format128) == .format32)
    }
}
