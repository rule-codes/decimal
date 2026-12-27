import Rounding
import Testing

@testable import Decimal

extension `Decimal.Format128 Tests` {
    @Suite struct `IEEE 754 Operations` {
        static func read(_ text: String) throws(Decimal.Error) -> Decimal.Format128 {
            try Decimal.Format128.text(Array(text.utf8))
        }

        @Test func `each value is in one class`() throws {
            let least = Decimal.Format128.leastNormalMagnitude
            #expect(least == (try Self.read("1e-6143")))
            #expect(least.isNormal && !least.isSubnormal && least.isFinite)
            let below = least.nextDown
            #expect(below.isSubnormal && !below.isNormal && below.isFinite && !below.isZero)
            for zero in [Decimal.Format128.zero(), .zero(sign: .minus)] {
                #expect(zero.isZero && zero.isFinite && !zero.isNormal && !zero.isSubnormal)
            }
            #expect(Decimal.Format128.infinity.isInfinite && !Decimal.Format128.infinity.isFinite && !Decimal.Format128.infinity.isZero)
            #expect(Decimal.Format128.signalingNaN.isSignalingNaN && Decimal.Format128.signalingNaN.isNaN && !Decimal.Format128.signalingNaN.isFinite)
            #expect(Decimal.Format128.nan.isNaN && !Decimal.Format128.nan.isSignalingNaN && !Decimal.Format128.nan.isZero)
        }

        @Test func `a coefficient above the maximum is zero and not canonical`() {
            let value = Decimal.Format128(high: (6_176 << 49) | 0x0001_FFFF_FFFF_FFFF, low: .max)
            #expect(value.isZero)
            #expect(!value.isCanonical)
            #expect(Decimal.Format128(1).isCanonical && Decimal.Format128.infinity.isCanonical && Decimal.Format128.nan.isCanonical)
        }

        @Test func `pi is rounded toward zero`() throws {
            #expect(Decimal.Format128.pi == (try Self.read("3.141592653589793238462643383279502")))
        }

        @Test func `sign operations change only the sign`() {
            #expect(Decimal.Format128(signOf: -2, magnitudeOf: 3) == -3)
            #expect(Decimal.Format128(signOf: 2, magnitudeOf: -3) == 3)
            #expect((-3 as Decimal.Format128).magnitude == 3 && (3 as Decimal.Format128).magnitude == 3)
            var value: Decimal.Format128 = 3
            value.negate()
            #expect(value == -3)
        }

        @Test func `the comparison predicates are false for NaN`() {
            let one: Decimal.Format128 = 1
            #expect(one.isEqual(to: 1) && !one.isEqual(to: 2) && !Decimal.Format128.nan.isEqual(to: .nan))
            #expect(one.isLess(than: 2) && !one.isLess(than: 1) && !one.isLess(than: .nan))
            #expect(one.isLessThanOrEqualTo(2) && one.isLessThanOrEqualTo(1) && !one.isLessThanOrEqualTo(0))
            #expect(!one.isLessThanOrEqualTo(.nan))
        }

        @Test func `the operators and their assigning forms agree`() throws {
            let six: Decimal.Format128 = 6
            #expect(six + 4 == 10 && six - 4 == 2 && six * 4 == 24)
            #expect(six / 4 == (try Self.read("1.5")))
            var value = six
            value *= 4
            #expect(value == 24)
            value /= 16
            #expect(value == (try Self.read("1.5")))
            value.addProduct(2, 3)
            #expect(value == (try Self.read("7.5")))
            #expect(six.distance(to: 4) == -2)
            #expect(six.advanced(by: -2) == 4)
        }

        @Test func `integers of any width convert, rounding half to even`() throws {
            #expect(Decimal.Format128(-12_345 as Int16) == -12_345)
            #expect(Decimal.Format128(UInt64.max) == (try Self.read("18446744073709551615")))
            #expect(Decimal.Format128(UInt128(10_000_000_000_000_000_000_000_000_000_000_005) * 10 + 1) == (try Self.read("1.000000000000000000000000000000001e35")))
            #expect(Decimal.Format128(exactly: UInt64.max) == nil)
            #expect(Decimal.Format128(exactly: 12_345 as Int16) == 12_345)
        }

        @Test func `an integer converts exactly or not at all`() throws {
            let cases: [(String, Int64?, UInt64?)] = [
                ("0", 0, 0), ("-0", 0, 0), ("42", 42, 42), ("4.20e1", 42, 42), ("4.2", nil, nil), ("0.42", nil, nil), ("42e2", 4_200, 4_200),
                ("-42", -42, nil), ("-420e-1", -42, nil), ("-42e2", -4_200, nil), ("18446744073709551615", nil, .max), ("18446744073709551616", nil, nil),
                ("9223372036854775807", .max, 9_223_372_036_854_775_807), ("-9223372036854775808", .min, nil), ("2e19", nil, nil),
                ("184467440737095516160e-1", nil, nil), ("1e-30", nil, nil), ("inf", nil, nil), ("nan", nil, nil),
            ]
            for (text, signed, unsigned) in cases {
                let value = try Self.read(text)
                #expect(Int64(exactly: value) == signed, "\(text)")
                #expect(UInt64(exactly: value) == unsigned, "\(text)")
            }
        }

        @Test func `equal values hash alike`() throws {
            let one = try [Self.read("1"), Self.read("1.0"), Self.read("10e-1")]
            #expect(Set(one).count == 1)
            #expect(Set([Decimal.Format128.zero(), .zero(sign: .minus)]).count == 1)
            #expect(Set([Decimal.Format128.infinity, -.infinity, .infinity]).count == 2)
            #expect(Decimal.Format128.nan.hashValue == Decimal.Format128.signalingNaN.hashValue)
        }

        @Test func `invalid operations give NaN and raise the invalid flag`() {
            let infinity = Decimal.Format128.infinity
            let zero = Decimal.Format128.zero()
            let invalid = [
                infinity.operation.add(-infinity), infinity.operation.multiply(zero), zero.operation.multiply(infinity),
                infinity.operation.divide(infinity), zero.operation.divide(zero),
                infinity.operation.fuse(zero, 1), zero.operation.fuse(infinity, 1), infinity.operation.fuse(1, -infinity),
            ]
            for outcome in invalid {
                #expect(outcome.value.isNaN && !outcome.value.isSignalingNaN)
                #expect(outcome.status == .invalid)
            }
        }

        @Test func `a signaling NaN in any place becomes quiet, keeps its payload and is invalid`() {
            let signaling = Decimal.Format128.nan(kind: .signaling, payload: Decimal.Payload(7))
            let quiet = Decimal.Format128.nan(payload: Decimal.Payload(7))
            let one: Decimal.Format128 = 1
            let outcomes = [
                signaling.operation.add(one), one.operation.add(signaling),
                signaling.operation.multiply(one), one.operation.multiply(signaling),
                signaling.operation.divide(one), one.operation.divide(signaling),
                signaling.operation.fuse(one, one), one.operation.fuse(signaling, one), one.operation.fuse(one, signaling),
            ]
            for outcome in outcomes {
                #expect(outcome.value.operation.order(quiet) == .equal)
                #expect(outcome.status == .invalid)
            }
        }

        @Test func `infinities and signed zeros follow the sign rules`() {
            let infinity = Decimal.Format128.infinity
            let zero = Decimal.Format128.zero()
            let negativeZero = Decimal.Format128.zero(sign: .minus)
            #expect(infinity.operation.fuse(-2, 1).value == -infinity)
            #expect(Decimal.Format128(2).operation.fuse(3, -infinity).value == -infinity)
            #expect(infinity.operation.multiply(-2).value == -infinity)
            #expect(Decimal.Format128(-2).operation.multiply(infinity).value == -infinity)
            #expect(negativeZero.operation.add(negativeZero).value.sign == .minus)
            #expect(zero.operation.add(negativeZero).value.sign == .plus)
            #expect(negativeZero.operation.add(zero).value.sign == .plus)
            #expect(zero.operation.fuse(-1, negativeZero).value.sign == .minus)
            #expect(zero.operation.fuse(-1, zero).value.sign == .plus)
            #expect(zero.operation.multiply(-1).value.sign == .minus)
            #expect(Decimal.Format128(1).operation.divide(negativeZero) == Decimal.Outcome(value: -infinity, status: .divide))
        }

        @Test func `infinities and zeros compare by sign and value`() {
            let infinity = Decimal.Format128.infinity
            let zero = Decimal.Format128.zero()
            let negativeZero = Decimal.Format128.zero(sign: .minus)
            #expect(infinity.operation.compare(infinity) == .equal && (-infinity).operation.compare(infinity) == .less)
            #expect(infinity.operation.compare(1) == .greater && Decimal.Format128(1).operation.compare(infinity) == .less)
            #expect(zero.operation.compare(negativeZero) == .equal && zero.operation.compare(1) == .less)
            #expect(Decimal.Format128(1).operation.compare(zero) == .greater && Decimal.Format128(1).operation.compare(.nan) == .unordered)
            #expect(negativeZero.operation.order(zero) == .less && zero.operation.order(negativeZero) == .greater)
            #expect(zero.operation.order(zero) == .equal && zero.operation.order(1) == .less)
            #expect(Decimal.Format128.nan.operation.order(infinity) == .greater && Decimal.Format128.signalingNaN.operation.order(.nan) == .less)
            #expect(Decimal.Format128.signalingNaN.operation.order(.signalingNaN) == .equal)
        }

        @Test func `a context rounds to its precision and direction`() throws {
            let context = Decimal.Context(precision: try #require(Decimal.Precision(rawValue: 3)), rounding: .down, exponent: Decimal.Format128.exponent)
            #expect(Decimal.Format128(2).operation.divide(3, context: context) == Decimal.Outcome(value: try Self.read("0.666"), status: .inexact))
            #expect(Decimal.Format128(1_111).operation.multiply(1, context: context) == Decimal.Outcome(value: 1_110, status: .inexact))
            #expect(Decimal.Precision.format32 < .format64 && Decimal.Precision.format64 < .format128)
        }

        @Test func `an addend too small to show still decides a directed rounding`() throws {
            func context(_ rounding: Rounding::Rounding) -> Decimal.Context {
                Decimal.Context(precision: Decimal.Format128.precision, rounding: rounding, exponent: Decimal.Format128.exponent)
            }
            let one: Decimal.Format128 = 1
            let tiny = try Self.read("1e-90")
            #expect(one.operation.add(tiny, context: context(.up)) == Decimal.Outcome(value: one.nextUp, status: .inexact))
            #expect(tiny.operation.add(one, context: context(.up)) == Decimal.Outcome(value: one.nextUp, status: .inexact))
            #expect(one.operation.add(-tiny, context: context(.down)) == Decimal.Outcome(value: one.nextDown, status: .inexact))
            #expect((-tiny).operation.add(one, context: context(.up)) == Decimal.Outcome(value: one, status: .inexact))
            #expect(one.operation.add(-tiny) == Decimal.Outcome(value: one, status: .inexact))
        }

        @Test func `a trapped flag throws the outcome and an untrapped one returns the value`() throws {
            var context = Decimal.Context.format128
            let one: Decimal.Format128 = 1
            #expect(try one.operation.divide(3, trapping: context) == one / 3)
            context.traps = [.inexact, .divide, .invalid]
            #expect(try one.operation.add(2, trapping: context) == 3)
            #expect(try one.operation.multiply(2, trapping: context) == 2)
            #expect(try one.operation.fuse(2, 3, trapping: context) == 5)
            #expect(throws: Decimal.Trap(flag: .inexact, status: .inexact, value: one / 3)) {
                try one.operation.divide(3, trapping: context)
            }
            #expect(throws: Decimal.Trap(flag: .divide, status: .divide, value: Decimal.Format128.infinity)) {
                try one.operation.divide(0, trapping: context)
            }
        }

        @Test func `infinity, NaN and the exponent are read in either case`() throws {
            for text in ["inf", "INF", "infinity", "INFINITY", "+Infinity"] {
                #expect(try Self.read(text) == .infinity, "\(text)")
            }
            #expect(try Self.read("-inf") == -.infinity)
            for text in ["nan", "NAN", "NaN"] {
                #expect(try Self.read(text).isNaN, "\(text)")
            }
            #expect(try Self.read("1e2") == Self.read("1E+2"))
            for text in ["infinitx", "infx", "nanx", "in", "1x", "1e", "1ex"] {
                #expect(throws: Decimal.Error.self, "\(text)") { try Self.read(text) }
            }
        }
    }
}
