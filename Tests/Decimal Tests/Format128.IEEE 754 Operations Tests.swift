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
            #expect(value.exponent == .min && value.significand == 0 && value.squareRoot() == 0)
            #expect(Decimal.Format128(1).operation.divide(value) == Decimal.Outcome(value: .infinity, status: .divide))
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
            #expect(Decimal.Format128(exactly: UInt64.max).flatMap { UInt64(exactly: $0) } == .max)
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

        @Test func `encode gives nothing for a value outside the format`() {
            #expect(Decimal.Format128.encode(sign: .plus, exponent: 6_111, coefficient: 9_999_999_999_999_999_999_999_999_999_999_999) == .greatestFiniteMagnitude)
            #expect(Decimal.Format128.encode(sign: .minus, exponent: -6_176, coefficient: 1) == -.leastNonzeroMagnitude)
            #expect(Decimal.Format128.encode(sign: .plus, exponent: 0, coefficient: 10_000_000_000_000_000_000_000_000_000_000_000) == nil)
            #expect(Decimal.Format128.encode(sign: .plus, exponent: 6_112, coefficient: 1) == nil)
            #expect(Decimal.Format128.encode(sign: .plus, exponent: -6_177, coefficient: 1) == nil)
        }

        @Test func `the remainder of a division by infinity is the dividend`() {
            for value in [5, -5, 0] as [Decimal.Format128] {
                for infinity in [Decimal.Format128.infinity, -.infinity] {
                    #expect(value.remainder(dividingBy: infinity).bits == value.bits)
                    #expect(value.truncatingRemainder(dividingBy: infinity).bits == value.bits)
                }
            }
        }

        @Test func `a remainder without a value is NaN`() {
            #expect(Decimal.Format128.nan.remainder(dividingBy: 2).isNaN && Decimal.Format128(2).remainder(dividingBy: .nan).isNaN)
            #expect(Decimal.Format128.infinity.remainder(dividingBy: 2).isNaN && Decimal.Format128(2).remainder(dividingBy: 0).isNaN)
            #expect(Decimal.Format128(0).remainder(dividingBy: 0).isNaN)
        }

        @Test func `a remainder is exact at the ends of the format`() throws {
            #expect(try Self.read("-7").remainder(dividingBy: 2) == 1)
            #expect(try Self.read("3").remainder(dividingBy: 2) == -1 && Self.read("1").remainder(dividingBy: 2) == 1)
            #expect(try Self.read("7").remainder(dividingBy: Self.read("1e1")) == -3)
            #expect(try Self.read("1").truncatingRemainder(dividingBy: Self.read("1e1")).bits == Self.read("1").bits)
            #expect(try Self.read("0e2").remainder(dividingBy: Self.read("7.00")).bits == Self.read("0e2").bits)
            #expect(Decimal.Format128.greatestFiniteMagnitude.truncatingRemainder(dividingBy: 7) == 4)
            #expect(try Self.read("1").remainder(dividingBy: .greatestFiniteMagnitude) == 1)
            #expect(try Self.read("1e1").remainder(dividingBy: 3).quantum == 0 && Self.read("4.0").remainder(dividingBy: 3).quantum == -1)
        }

        @Test func `a power of ten beyond an end of the format is taken up by the coefficient`() {
            let one: Decimal.Format128 = 1
            func scaled(_ exponent: Int, _ significand: Decimal.Format128 = 1) -> Decimal.Format128 {
                Decimal.Format128(sign: .plus, exponent: exponent, significand: significand)
            }
            #expect(scaled(6_111).coefficient == 1 && scaled(6_111).quantum == 6_111)
            #expect(scaled(6_111 + 2).coefficient == 100 && scaled(6_111 + 2).quantum == 6_111)
            #expect(scaled(6_111 + 33).isFinite && scaled(6_111 + 33 + 1) == .infinity)
            #expect(Decimal.Format128(sign: .minus, exponent: .max, significand: 1) == -.infinity)
            #expect(scaled(-6_176) == .leastNonzeroMagnitude && scaled(-6_176).coefficient == 1)
            #expect(scaled(-6_176 - 1, 26) == scaled(-6_176, 3) && scaled(-6_176 - 1, 25) == scaled(-6_176, 2))
            #expect(scaled(.min) == 0 && scaled(.min).quantum == -6_176)
            #expect(scaled(3, 0) == 0 && scaled(3, .infinity) == .infinity && scaled(3, .nan).isNaN)
            #expect(scaled(0) == one)
        }

        @Test func `the parts of a value without digits follow the standard library`() {
            let infinity = Decimal.Format128.infinity
            #expect(infinity.exponent == .max && Decimal.Format128.nan.exponent == .max && Decimal.Format128(0).exponent == .min)
            #expect(Decimal.Format128.nan.significand.isNaN && (-infinity).significand == infinity)
            #expect(Decimal.Format128(0).significand == 0 && Decimal.Format128(-20).significand == 2)
            #expect(infinity.ulp.isNaN && Decimal.Format128.nan.ulp.isNaN)
            #expect(Decimal.Format128(0).ulp == .leastNonzeroMagnitude && Decimal.Format128.leastNonzeroMagnitude.ulp == .leastNonzeroMagnitude)
        }

        @Test func `the next value passes each end of the format`() throws {
            #expect(Decimal.Format128.nan.nextUp.isNaN && Decimal.Format128.infinity.nextUp == .infinity)
            #expect((-Decimal.Format128.infinity).nextUp == -.greatestFiniteMagnitude)
            #expect(Decimal.Format128.infinity.nextDown == .greatestFiniteMagnitude)
            #expect(try Self.read("9.999999999999999999999999999999999E6143").nextUp == Self.read("1.000000000000000000000000000000000E6144"))
            #expect((-Decimal.Format128.leastNonzeroMagnitude).nextUp.isZero && (-Decimal.Format128.leastNonzeroMagnitude).nextUp.sign == .minus)
            #expect(try Self.read("-1.000000000000000000000000000000000e-6143").nextUp == Self.read("-999999999999999999999999999999999e-6176"))
            #expect(try Self.read("-2").nextUp == Self.read("-1.999999999999999999999999999999999"))
        }

        @Test func `rounding to an integer leaves a value without a fraction alone`() throws {
            #expect(Decimal.Format128.nan.rounded().isNaN && (-Decimal.Format128.infinity).rounded() == -.infinity)
            #expect(try Self.read("12e3").rounded().quantum == 3 && Self.read("12").rounded().quantum == 0)
            #expect(try Self.read("0.04").rounded().quantum == 0)
        }

        @Test func `an exact square root keeps half the exponent`() throws {
            #expect(Decimal.Format128.nan.squareRoot().isNaN && Decimal.Format128.infinity.squareRoot() == .infinity)
            #expect(Decimal.Format128.zero(sign: .minus).squareRoot().bits == Decimal.Format128.zero(sign: .minus).bits)
            for (square, root) in [("144", "12"), ("100", "10"), ("1.00", "1.0"), ("4e6", "2e3"), ("9.0", "3.0"), ("40e1", "20")] {
                #expect(try Self.read(square).squareRoot().bits == Self.read(root).bits, "\(square)")
            }
            #expect(try Self.read("10").squareRoot() == Self.read("3.162277660168379331998893544432719"))
        }

        @Test func `different numbers hash differently, also from zero and infinity`() {
            let values: [Decimal.Format128] = [1, 2, 3, -1, 0, .infinity, -.infinity, .nan]
            #expect(Set(values.map(\.hashValue)).count == values.count)
        }

        @Test func `an integer keeps each digit that is lost in the rounding`() throws {
            #expect(Decimal.Format128((9_999_999_999_999_999_999_999_999_999_999_998 as UInt128) * 1_000 + 500).coefficient == 9_999_999_999_999_999_999_999_999_999_999_998)
            #expect(Decimal.Format128((9_999_999_999_999_999_999_999_999_999_999_998 as UInt128) * 1_000 + 501).coefficient == 9_999_999_999_999_999_999_999_999_999_999_999)
            #expect(Decimal.Format128(0 as Int).bits == Decimal.Format128.zero().bits && Decimal.Format128(-0 as Int64).bits == Decimal.Format128.zero().bits)
            #expect(Int64(exactly: Decimal.Format128(-12 as Int64)) == -12 && Decimal.Format128(0 as UInt64).bits == Decimal.Format128.zero().bits)
        }

        @Test func `a quiet NaN passes through each operation and raises nothing`() {
            let first = Decimal.Format128.nan(payload: Decimal.Payload(7))
            let second = Decimal.Format128.nan(payload: Decimal.Payload(8))
            let one: Decimal.Format128 = 1
            for outcome in [
                first.operation.add(second), first.operation.multiply(second), first.operation.divide(second), first.operation.fuse(second, one),
                one.operation.add(first), one.operation.multiply(first), one.operation.divide(first), one.operation.fuse(first, second), one.operation.fuse(one, first),
            ] {
                #expect(outcome.value.bits == first.bits && outcome.status == .none)
            }
        }

        @Test func `an infinite operand decides the result without a flag`() {
            let infinity = Decimal.Format128.infinity
            let two: Decimal.Format128 = 2
            let outcomes: [(Decimal.Outcome<Decimal.Format128>, Decimal.Format128)] = [
                (infinity.operation.add(infinity), infinity), (infinity.operation.add(-two), infinity), (two.operation.add(-infinity), -infinity),
                (infinity.operation.divide(-two), -infinity), (infinity.operation.divide(0), infinity),
                (infinity.operation.fuse(two, infinity), infinity), (two.operation.fuse(infinity, 1), infinity),
            ]
            for (outcome, expected) in outcomes {
                #expect(outcome.value == expected && outcome.status == .none)
            }
            for dividend in [two, 0] {
                let outcome = dividend.operation.divide(-infinity)
                #expect(outcome.value.isZero && outcome.value.sign == .minus && outcome.status == .none)
            }
        }

        @Test func `a zero operand leaves the other value as it is`() throws {
            let zero = Decimal.Format128.zero()
            let value = try Self.read("2.50")
            #expect(value.operation.add(zero).value.bits == value.bits && zero.operation.add(value).value.bits == value.bits)
            #expect(zero.operation.fuse(3, value).value.bits == value.bits && Decimal.Format128(3).operation.fuse(zero, value).value.bits == value.bits)
            #expect(try Decimal.Format128(3).operation.fuse(-2, zero).value == -6 && Decimal.Format128(3).operation.fuse(2, value).value == Self.read("8.5"))
            #expect(try Self.read("3").operation.fuse(2, Self.read("0.00")).value.quantum == 0)
            #expect(zero.operation.divide(-3).value.sign == .minus && zero.operation.divide(-3) == Decimal.Outcome(value: zero, status: .none))
            #expect(zero.operation.multiply(-3).value.isZero && Decimal.Format128(3).operation.multiply(zero).value.isZero)
        }

        @Test func `opposite values cancel to a zero with the sign of the rounding`() throws {
            var down = Decimal.Context.format128
            down.rounding = .down
            let three: Decimal.Format128 = 3
            let zero = Decimal.Format128.zero()
            for (context, sign) in [(Decimal.Context.format128, FloatingPointSign.plus), (down, .minus)] {
                for outcome in [
                    try three.operation.add(Self.read("-3.0"), context: context), three.operation.fuse(2, -6, context: context),
                    zero.operation.add(-zero, context: context), zero.operation.fuse(1, -zero, context: context),
                ] {
                    #expect(outcome.value.isZero && outcome.value.sign == sign && outcome.status == .none)
                }
            }
            #expect((-zero).operation.add(-zero, context: down).value.sign == .minus && zero.operation.add(zero).value.sign == .plus)
        }

        @Test func `values with other exponents and signs add up in either order`() throws {
            let large = try Self.read("2e3")
            let small: Decimal.Format128 = -5
            let most: Decimal.Format128 = -7_000
            #expect(large + small == 1_995 && small + large == 1_995)
            #expect(large + most == -5_000 && most + large == -5_000)
            #expect(large.negated + small == -2_005 && small + large.negated == -2_005)
            let greatest = Decimal.Format128.greatestFiniteMagnitude.significand
            let third = greatest / 3
            #expect(third + third + third == greatest && greatest - third == third + third)
        }

        @Test func `numbers compare by value whatever their exponents`() throws {
            let texts = ["-2e3000", "-1e39", "-2e30", "-3.5", "-3", "-0.02", "0", "0.02", "0.3", "2.99", "3", "3.01", "9999999999999999", "1e16", "1.1e16", "2e30", "3e33", "1e39", "1.1e39", "2e3000"]
            let values = try texts.map { try Self.read($0) }
            for (index, value) in values.enumerated() {
                #expect(value.operation.compare(value) == .equal && value.operation.order(value) == .equal)
                for other in values[(index + 1)...] {
                    #expect(value.operation.compare(other) == .less && other.operation.compare(value) == .greater)
                    #expect(value.operation.order(other) == .less && other.operation.order(value) == .greater)
                }
            }
            #expect(try Self.read("3.00").operation.compare(3) == .equal && Decimal.Format128(3).operation.compare(Self.read("3.00")) == .equal)
            #expect(try Self.read("3000").operation.compare(Self.read("3e3")) == .equal && Decimal.Format128.nan.operation.compare(3) == .unordered)
            #expect(Decimal.Format128.infinity.operation.compare(-.infinity) == .greater && (-Decimal.Format128.infinity).operation.compare(3) == .less)
            #expect(Decimal.Format128(3).operation.compare(-.infinity) == .greater)
        }

        @Test func `the total order puts a negative NaN first and a positive one last`() {
            let quiet = Decimal.Format128.nan(payload: Decimal.Payload(1))
            let more = Decimal.Format128.nan(payload: Decimal.Payload(2))
            let signaling = Decimal.Format128.signalingNaN
            let order: [Decimal.Format128] = [
                more.negated, quiet.negated, signaling.negated, -.infinity, -1, .zero(sign: .minus), .zero(), 1, .infinity, signaling, quiet, more,
            ]
            for (index, value) in order.enumerated() {
                #expect(value.operation.order(value) == .equal)
                for other in order[(index + 1)...] {
                    #expect(value.operation.order(other) == .less && other.operation.order(value) == .greater)
                }
            }
        }

        @Test func `zero has the exponent zero`() {
            #expect(Decimal.Format128.zero().quantum == 0 && Decimal.Format128.zero(sign: .minus).quantum == 0)
            var buffer: [UInt8] = []
            Decimal.Format128.zero().text.render(appending: &buffer)
            #expect(String(decoding: buffer, as: UTF8.self) == "0")
        }

        @Test func `an integer that rounds past the greatest exponent is infinite`() {
            let greatest = Decimal.Format128(rounding: 9_999_999_999_999_999_999_999_999_999_999_999, exponent: 6_111, sign: .plus, sticky: false)
            #expect(greatest == .greatestFiniteMagnitude)
            #expect(Decimal.Format128(rounding: 9_999_999_999_999_999_999_999_999_999_999_999, exponent: 6_111, sign: .plus, sticky: true) == .greatestFiniteMagnitude)
            #expect(Decimal.Format128(rounding: 99_999_999_999_999_999_999_999_999_999_999_995, exponent: 6_110, sign: .minus, sticky: false) == -.infinity)
            #expect(Decimal.Format128(rounding: 99_999_999_999_999_999_999_999_999_999_999_985, exponent: 6_110, sign: .minus, sticky: false) == -greatest.nextDown)
        }

        @Test func `a quotient is inexact when anything is left over, and only then`() throws {
            var up = Decimal.Context.format128
            up.rounding = .up
            #expect(try Decimal.Format128(6).operation.divide(4, context: up) == Decimal.Outcome(value: Self.read("1.5"), status: .none))
            #expect(
                try Decimal.Format128(58).operation.divide(Self.read("6067346827357078099190063157422827"), context: up)
                    == Decimal.Outcome(value: Self.read("9559367817656908623300694790524632E-66"), status: .inexact)
            )
        }

        @Test func `a product past the greatest value is infinite with the sign of the product`() {
            let greatest = Decimal.Format128.greatestFiniteMagnitude
            #expect(greatest.operation.multiply(-10) == Decimal.Outcome(value: -.infinity, status: [.overflow, .inexact]))
            #expect(greatest.operation.add(greatest) == Decimal.Outcome(value: .infinity, status: [.overflow, .inexact]))
        }

        @Test func `an exact context raises inexact where digits are lost`() throws {
            var exact = Decimal.Context.format128
            exact.rounding = .exact
            #expect(try Decimal.Format128(6).operation.divide(4, context: exact) == Decimal.Outcome(value: Self.read("1.5"), status: .none))
            #expect(try Decimal.Format128(2).operation.divide(3, context: exact) == Decimal.Outcome(value: Self.read("6666666666666666666666666666666666E-34"), status: .inexact))
            let greatest = Decimal.Format128.greatestFiniteMagnitude
            #expect(greatest.operation.multiply(-10, context: exact) == Decimal.Outcome(value: -.infinity, status: [.overflow, .inexact]))
        }

        @Test func `a sum above 128 bits keeps its carry`() throws {
            let large = try Self.read("3402823669209384634633746074317682E5")
            let most = try Self.read("9999999999999999999999999999999999")
            let sum = Decimal.Outcome(value: try Self.read("3402923669209384634633746074317682E5"), status: .inexact)
            #expect(large.operation.add(most) == sum && most.operation.add(large) == sum)
        }

        @Test func `a divisor far above the dividend leaves the dividend`() throws {
            let greatest = Decimal.Format128.greatestFiniteMagnitude.significand
            for text in ["1e34", "9999999999999999999999999999999999e4", "9999999999999999999999999999999999e5", "1e40", "1e6111"] {
                for value in try [Self.read("5"), Self.read("-5.0")] {
                    #expect(try value.remainder(dividingBy: Self.read(text)).bits == value.bits, "\(text)")
                    #expect(try value.truncatingRemainder(dividingBy: Self.read(text)).bits == value.bits, "\(text)")
                }
            }
            #expect(try greatest.remainder(dividingBy: 10) == Self.read("-1e-33"))
            #expect(try Self.read("9e33").remainder(dividingBy: Self.read("1e34")) == Self.read("-1e33"))
        }

        @Test func `a power of ten scales over the whole range of the format`() {
            let least = Decimal.Format128.leastNonzeroMagnitude
            #expect(Decimal.Format128(sign: .plus, exponent: 6_176 + 6_111, significand: least).operation.order(Decimal.Format128(sign: .plus, exponent: 6_111, significand: 1)) == .equal)
            #expect(Decimal.Format128(sign: .plus, exponent: -6_111 - 6_176, significand: Decimal.Format128(sign: .plus, exponent: 6_111, significand: 1)) == least)
            #expect(Decimal.Format128(sign: .plus, exponent: 2_000, significand: 1).exponent == 2_000)
        }
    }
}

extension Decimal.Format128 {
    fileprivate var bits: UInt128 { UInt128(high) << 64 | UInt128(low) }
}
