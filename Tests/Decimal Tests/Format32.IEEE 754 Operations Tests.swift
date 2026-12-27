import Rounding
import Testing

@testable import Decimal

extension `Decimal.Format32 Tests` {
    @Suite struct `IEEE 754 Operations` {
        static func read(_ text: String) throws(Decimal.Error) -> Decimal.Format32 {
            try Decimal.Format32.text(Array(text.utf8))
        }

        @Test func `each value is in one class`() throws {
            let least = Decimal.Format32.leastNormalMagnitude
            #expect(least == (try Self.read("1e-95")))
            #expect(least.isNormal && !least.isSubnormal && least.isFinite)
            let below = least.nextDown
            #expect(below.isSubnormal && !below.isNormal && below.isFinite && !below.isZero)
            for zero in [Decimal.Format32.zero(), .zero(sign: .minus)] {
                #expect(zero.isZero && zero.isFinite && !zero.isNormal && !zero.isSubnormal)
            }
            #expect(Decimal.Format32.infinity.isInfinite && !Decimal.Format32.infinity.isFinite && !Decimal.Format32.infinity.isZero)
            #expect(Decimal.Format32.signalingNaN.isSignalingNaN && Decimal.Format32.signalingNaN.isNaN && !Decimal.Format32.signalingNaN.isFinite)
            #expect(Decimal.Format32.nan.isNaN && !Decimal.Format32.nan.isSignalingNaN && !Decimal.Format32.nan.isZero)
        }

        @Test func `a coefficient above the maximum is zero and not canonical`() {
            let value = Decimal.Format32(bits: 0x6000_0000 | (101 << 21) | 0x001F_FFFF)
            #expect(value.isZero)
            #expect(!value.isCanonical)
            #expect(Decimal.Format32(1).isCanonical && Decimal.Format32.infinity.isCanonical && Decimal.Format32.nan.isCanonical)
        }

        @Test func `pi is rounded toward zero`() throws {
            #expect(Decimal.Format32.pi == (try Self.read("3.141592")))
        }

        @Test func `sign operations change only the sign`() {
            #expect(Decimal.Format32(signOf: -2, magnitudeOf: 3) == -3)
            #expect(Decimal.Format32(signOf: 2, magnitudeOf: -3) == 3)
            #expect((-3 as Decimal.Format32).magnitude == 3 && (3 as Decimal.Format32).magnitude == 3)
            var value: Decimal.Format32 = 3
            value.negate()
            #expect(value == -3)
        }

        @Test func `the comparison predicates are false for NaN`() {
            let one: Decimal.Format32 = 1
            #expect(one.isEqual(to: 1) && !one.isEqual(to: 2) && !Decimal.Format32.nan.isEqual(to: .nan))
            #expect(one.isLess(than: 2) && !one.isLess(than: 1) && !one.isLess(than: .nan))
            #expect(one.isLessThanOrEqualTo(2) && one.isLessThanOrEqualTo(1) && !one.isLessThanOrEqualTo(0))
            #expect(!one.isLessThanOrEqualTo(.nan))
        }

        @Test func `the operators and their assigning forms agree`() throws {
            let six: Decimal.Format32 = 6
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
            #expect(Decimal.Format32(-12_345 as Int16) == -12_345)
            #expect(Decimal.Format32(UInt128(10_000_005) * 10_000_000_000_000_000 + 1) == (try Self.read("1.000001e23")))
            #expect(Decimal.Format32(exactly: Int64.max) == nil)
            #expect(Decimal.Format32(10_000_000 as UInt32) == 10_000_000 && Decimal.Format32(10_000_001 as UInt32) == nil)
            #expect(Decimal.Format32(exactly: 12_345 as Int16) == 12_345)
        }

        @Test func `an integer converts exactly or not at all`() throws {
            let cases: [(String, Int32?, UInt32?)] = [
                ("0", 0, 0), ("-0", 0, 0), ("42", 42, 42), ("4.20e1", 42, 42), ("4.2", nil, nil), ("0.42", nil, nil), ("42e2", 4_200, 4_200),
                ("-42", -42, nil), ("-420e-1", -42, nil), ("-42e2", -4_200, nil), ("3e9", nil, 3_000_000_000), ("-3e9", nil, nil), ("5e9", nil, nil),
                ("1e-30", nil, nil), ("inf", nil, nil), ("nan", nil, nil),
            ]
            for (text, signed, unsigned) in cases {
                let value = try Self.read(text)
                #expect(Int32(exactly: value) == signed, "\(text)")
                #expect(UInt32(exactly: value) == unsigned, "\(text)")
            }
        }

        @Test func `equal values hash alike`() throws {
            let one = try [Self.read("1"), Self.read("1.0"), Self.read("10e-1")]
            #expect(Set(one).count == 1)
            #expect(Set([Decimal.Format32.zero(), .zero(sign: .minus)]).count == 1)
            #expect(Set([Decimal.Format32.infinity, -.infinity, .infinity]).count == 2)
            #expect(Decimal.Format32.nan.hashValue == Decimal.Format32.signalingNaN.hashValue)
        }

        @Test func `invalid operations give NaN and raise the invalid flag`() {
            let infinity = Decimal.Format32.infinity
            let zero = Decimal.Format32.zero()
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
            let signaling = Decimal.Format32.nan(kind: .signaling, payload: Decimal.Payload(7))
            let quiet = Decimal.Format32.nan(payload: Decimal.Payload(7))
            let one: Decimal.Format32 = 1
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
            let infinity = Decimal.Format32.infinity
            let zero = Decimal.Format32.zero()
            let negativeZero = Decimal.Format32.zero(sign: .minus)
            #expect(infinity.operation.fuse(-2, 1).value == -infinity)
            #expect(Decimal.Format32(2).operation.fuse(3, -infinity).value == -infinity)
            #expect(infinity.operation.multiply(-2).value == -infinity)
            #expect(Decimal.Format32(-2).operation.multiply(infinity).value == -infinity)
            #expect(negativeZero.operation.add(negativeZero).value.sign == .minus)
            #expect(zero.operation.add(negativeZero).value.sign == .plus)
            #expect(negativeZero.operation.add(zero).value.sign == .plus)
            #expect(zero.operation.fuse(-1, negativeZero).value.sign == .minus)
            #expect(zero.operation.fuse(-1, zero).value.sign == .plus)
            #expect(zero.operation.multiply(-1).value.sign == .minus)
            #expect(Decimal.Format32(1).operation.divide(negativeZero) == Decimal.Outcome(value: -infinity, status: .divide))
        }

        @Test func `infinities and zeros compare by sign and value`() {
            let infinity = Decimal.Format32.infinity
            let zero = Decimal.Format32.zero()
            let negativeZero = Decimal.Format32.zero(sign: .minus)
            #expect(infinity.operation.compare(infinity) == .equal && (-infinity).operation.compare(infinity) == .less)
            #expect(infinity.operation.compare(1) == .greater && Decimal.Format32(1).operation.compare(infinity) == .less)
            #expect(zero.operation.compare(negativeZero) == .equal && zero.operation.compare(1) == .less)
            #expect(Decimal.Format32(1).operation.compare(zero) == .greater && Decimal.Format32(1).operation.compare(.nan) == .unordered)
            #expect(negativeZero.operation.order(zero) == .less && zero.operation.order(negativeZero) == .greater)
            #expect(zero.operation.order(zero) == .equal && zero.operation.order(1) == .less)
            #expect(Decimal.Format32.nan.operation.order(infinity) == .greater && Decimal.Format32.signalingNaN.operation.order(.nan) == .less)
            #expect(Decimal.Format32.signalingNaN.operation.order(.signalingNaN) == .equal)
        }

        @Test func `a context rounds to its precision and direction`() throws {
            let context = Decimal.Context(precision: try #require(Decimal.Precision(rawValue: 3)), rounding: .down, exponent: Decimal.Format32.exponent)
            #expect(Decimal.Format32(2).operation.divide(3, context: context) == Decimal.Outcome(value: try Self.read("0.666"), status: .inexact))
            #expect(Decimal.Format32(1_111).operation.multiply(1, context: context) == Decimal.Outcome(value: 1_110, status: .inexact))
            #expect(Decimal.Precision.format32 < .format64 && Decimal.Precision.format64 < .format128)
        }

        @Test func `an addend too small to show still decides a directed rounding`() throws {
            func context(_ rounding: Rounding::Rounding) -> Decimal.Context {
                Decimal.Context(precision: Decimal.Format32.precision, rounding: rounding, exponent: Decimal.Format32.exponent)
            }
            let one: Decimal.Format32 = 1
            let tiny = try Self.read("1e-90")
            #expect(one.operation.add(tiny, context: context(.up)) == Decimal.Outcome(value: one.nextUp, status: .inexact))
            #expect(tiny.operation.add(one, context: context(.up)) == Decimal.Outcome(value: one.nextUp, status: .inexact))
            #expect(one.operation.add(-tiny, context: context(.down)) == Decimal.Outcome(value: one.nextDown, status: .inexact))
            #expect((-tiny).operation.add(one, context: context(.up)) == Decimal.Outcome(value: one, status: .inexact))
            #expect(one.operation.add(-tiny) == Decimal.Outcome(value: one, status: .inexact))
        }

        @Test func `a trapped flag throws the outcome and an untrapped one returns the value`() throws {
            var context = Decimal.Context.format32
            let one: Decimal.Format32 = 1
            #expect(try one.operation.divide(3, trapping: context) == one / 3)
            context.traps = [.inexact, .divide, .invalid]
            #expect(try one.operation.add(2, trapping: context) == 3)
            #expect(try one.operation.multiply(2, trapping: context) == 2)
            #expect(try one.operation.fuse(2, 3, trapping: context) == 5)
            #expect(throws: Decimal.Trap(flag: .inexact, status: .inexact, value: one / 3)) {
                try one.operation.divide(3, trapping: context)
            }
            #expect(throws: Decimal.Trap(flag: .divide, status: .divide, value: Decimal.Format32.infinity)) {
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
            #expect(Decimal.Format32.encode(sign: .plus, exponent: 90, coefficient: 9_999_999) == .greatestFiniteMagnitude)
            #expect(Decimal.Format32.encode(sign: .minus, exponent: -101, coefficient: 1) == -.leastNonzeroMagnitude)
            #expect(Decimal.Format32.encode(sign: .plus, exponent: 0, coefficient: 10_000_000) == nil)
            #expect(Decimal.Format32.encode(sign: .plus, exponent: 91, coefficient: 1) == nil)
            #expect(Decimal.Format32.encode(sign: .plus, exponent: -102, coefficient: 1) == nil)
        }

        @Test func `a context wider than the format divides to the digits of the format`() {
            let one: Decimal.Format32 = 1
            #expect(one.operation.divide(3, context: .format128) == one.operation.divide(3))
            #expect(Decimal.Format32.greatestFiniteMagnitude.operation.divide(7, context: .format128) == Decimal.Format32.greatestFiniteMagnitude.operation.divide(7))
        }

        @Test func `the remainder of a division by infinity is the dividend`() {
            for value in [5, -5, 0] as [Decimal.Format32] {
                for infinity in [Decimal.Format32.infinity, -.infinity] {
                    #expect(value.remainder(dividingBy: infinity).bits == value.bits)
                    #expect(value.truncatingRemainder(dividingBy: infinity).bits == value.bits)
                }
            }
        }

        @Test func `a remainder without a value is NaN`() {
            #expect(Decimal.Format32.nan.remainder(dividingBy: 2).isNaN && Decimal.Format32(2).remainder(dividingBy: .nan).isNaN)
            #expect(Decimal.Format32.infinity.remainder(dividingBy: 2).isNaN && Decimal.Format32(2).remainder(dividingBy: 0).isNaN)
            #expect(Decimal.Format32(0).remainder(dividingBy: 0).isNaN)
        }

        @Test func `a remainder is exact at the ends of the format`() throws {
            #expect(try Self.read("-7").remainder(dividingBy: 2) == 1)
            #expect(try Self.read("3").remainder(dividingBy: 2) == -1 && Self.read("1").remainder(dividingBy: 2) == 1)
            #expect(try Self.read("7").remainder(dividingBy: Self.read("1e1")) == -3)
            #expect(try Self.read("1").truncatingRemainder(dividingBy: Self.read("1e1")).bits == Self.read("1").bits)
            #expect(try Self.read("0e2").remainder(dividingBy: Self.read("7.00")).bits == Self.read("0e2").bits)
            #expect(Decimal.Format32.greatestFiniteMagnitude.truncatingRemainder(dividingBy: 7) == 2)
            #expect(try Self.read("1").remainder(dividingBy: .greatestFiniteMagnitude) == 1)
            #expect(try Self.read("1e1").remainder(dividingBy: 3).quantum == 0 && Self.read("4.0").remainder(dividingBy: 3).quantum == -1)
        }

        @Test func `a power of ten beyond an end of the format is taken up by the coefficient`() {
            let one: Decimal.Format32 = 1
            func scaled(_ exponent: Int, _ significand: Decimal.Format32 = 1) -> Decimal.Format32 {
                Decimal.Format32(sign: .plus, exponent: exponent, significand: significand)
            }
            #expect(scaled(90).coefficient == 1 && scaled(90).quantum == 90)
            #expect(scaled(90 + 2).coefficient == 100 && scaled(90 + 2).quantum == 90)
            #expect(scaled(90 + 6).isFinite && scaled(90 + 6 + 1) == .infinity)
            #expect(Decimal.Format32(sign: .minus, exponent: .max, significand: 1) == -.infinity)
            #expect(scaled(-101) == .leastNonzeroMagnitude && scaled(-101).coefficient == 1)
            #expect(scaled(-101 - 1, 26) == scaled(-101, 3) && scaled(-101 - 1, 25) == scaled(-101, 2))
            #expect(scaled(.min) == 0 && scaled(.min).quantum == -101)
            #expect(scaled(3, 0) == 0 && scaled(3, .infinity) == .infinity && scaled(3, .nan).isNaN)
            #expect(scaled(0) == one)
        }

        @Test func `the parts of a value without digits follow the standard library`() {
            let infinity = Decimal.Format32.infinity
            #expect(infinity.exponent == .max && Decimal.Format32.nan.exponent == .max && Decimal.Format32(0).exponent == .min)
            #expect(Decimal.Format32.nan.significand.isNaN && (-infinity).significand == infinity)
            #expect(Decimal.Format32(0).significand == 0 && Decimal.Format32(-20).significand == 2)
            #expect(infinity.ulp.isNaN && Decimal.Format32.nan.ulp.isNaN)
            #expect(Decimal.Format32(0).ulp == .leastNonzeroMagnitude && Decimal.Format32.leastNonzeroMagnitude.ulp == .leastNonzeroMagnitude)
        }

        @Test func `the next value passes each end of the format`() throws {
            #expect(Decimal.Format32.nan.nextUp.isNaN && Decimal.Format32.infinity.nextUp == .infinity)
            #expect((-Decimal.Format32.infinity).nextUp == -.greatestFiniteMagnitude)
            #expect(Decimal.Format32.infinity.nextDown == .greatestFiniteMagnitude)
            #expect(try Self.read("9.999999E95").nextUp == Self.read("1.000000E96"))
            #expect((-Decimal.Format32.leastNonzeroMagnitude).nextUp.isZero && (-Decimal.Format32.leastNonzeroMagnitude).nextUp.sign == .minus)
            #expect(try Self.read("-1.000000e-95").nextUp == Self.read("-999999e-101"))
            #expect(try Self.read("-2").nextUp == Self.read("-1.999999"))
        }

        @Test func `rounding to an integer leaves a value without a fraction alone`() throws {
            #expect(Decimal.Format32.nan.rounded().isNaN && (-Decimal.Format32.infinity).rounded() == -.infinity)
            #expect(try Self.read("12e3").rounded().quantum == 3 && Self.read("12").rounded().quantum == 0)
            #expect(try Self.read("0.04").rounded().quantum == 0)
        }

        @Test func `an exact square root keeps half the exponent`() throws {
            #expect(Decimal.Format32.nan.squareRoot().isNaN && Decimal.Format32.infinity.squareRoot() == .infinity)
            #expect(Decimal.Format32.zero(sign: .minus).squareRoot().bits == Decimal.Format32.zero(sign: .minus).bits)
            for (square, root) in [("144", "12"), ("100", "10"), ("1.00", "1.0"), ("4e6", "2e3"), ("9.0", "3.0"), ("40e1", "20")] {
                #expect(try Self.read(square).squareRoot().bits == Self.read(root).bits, "\(square)")
            }
            #expect(try Self.read("10").squareRoot() == Self.read("3.162278"))
        }

        @Test func `different numbers hash differently, also from zero and infinity`() {
            let values: [Decimal.Format32] = [1, 2, 3, -1, 0, .infinity, -.infinity, .nan]
            #expect(Set(values.map(\.hashValue)).count == values.count)
        }

        @Test func `an integer keeps each digit that is lost in the rounding`() throws {
            #expect(Decimal.Format32(UInt128(9_999_999 - 1) * 1_000_000_000_000_000_000_000 + 500_000_000_000_000_000_000).coefficient == 9_999_999 - 1)
            #expect(Decimal.Format32(UInt128(9_999_999 - 1) * 1_000_000_000_000_000_000_000 + 500_000_000_000_000_000_001).coefficient == 9_999_999)
            #expect(Decimal.Format32(0 as Int).bits == Decimal.Format32.zero().bits && Decimal.Format32(-0 as Int32)?.bits == Decimal.Format32.zero().bits)
            #expect(Decimal.Format32(-12 as Int32).flatMap { Int32(exactly: $0) } == -12 && Decimal.Format32(0 as UInt32)?.bits == Decimal.Format32.zero().bits)
        }

        @Test func `a quiet NaN passes through each operation and raises nothing`() {
            let first = Decimal.Format32.nan(payload: Decimal.Payload(7))
            let second = Decimal.Format32.nan(payload: Decimal.Payload(8))
            let one: Decimal.Format32 = 1
            for outcome in [
                first.operation.add(second), first.operation.multiply(second), first.operation.divide(second), first.operation.fuse(second, one),
                one.operation.add(first), one.operation.multiply(first), one.operation.divide(first), one.operation.fuse(first, second), one.operation.fuse(one, first),
            ] {
                #expect(outcome.value.bits == first.bits && outcome.status == .none)
            }
        }

        @Test func `an infinite operand decides the result without a flag`() {
            let infinity = Decimal.Format32.infinity
            let two: Decimal.Format32 = 2
            let outcomes: [(Decimal.Outcome<Decimal.Format32>, Decimal.Format32)] = [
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
            let zero = Decimal.Format32.zero()
            let value = try Self.read("2.50")
            #expect(value.operation.add(zero).value.bits == value.bits && zero.operation.add(value).value.bits == value.bits)
            #expect(zero.operation.fuse(3, value).value.bits == value.bits && Decimal.Format32(3).operation.fuse(zero, value).value.bits == value.bits)
            #expect(try Decimal.Format32(3).operation.fuse(-2, zero).value == -6 && Decimal.Format32(3).operation.fuse(2, value).value == Self.read("8.5"))
            #expect(try Self.read("3").operation.fuse(2, Self.read("0.00")).value.quantum == 0)
            #expect(zero.operation.divide(-3).value.sign == .minus && zero.operation.divide(-3) == Decimal.Outcome(value: zero, status: .none))
            #expect(zero.operation.multiply(-3).value.isZero && Decimal.Format32(3).operation.multiply(zero).value.isZero)
        }

        @Test func `opposite values cancel to a zero with the sign of the rounding`() throws {
            var down = Decimal.Context.format32
            down.rounding = .down
            let three: Decimal.Format32 = 3
            let zero = Decimal.Format32.zero()
            for (context, sign) in [(Decimal.Context.format32, FloatingPointSign.plus), (down, .minus)] {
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
            let small: Decimal.Format32 = -5
            let most: Decimal.Format32 = -7_000
            #expect(large + small == 1_995 && small + large == 1_995)
            #expect(large + most == -5_000 && most + large == -5_000)
            #expect(large.negated + small == -2_005 && small + large.negated == -2_005)
            let greatest = Decimal.Format32.greatestFiniteMagnitude.significand
            let third = greatest / 3
            #expect(third + third + third == greatest && greatest - third == third + third)
        }

        @Test func `numbers compare by value whatever their exponents`() throws {
            let texts = ["-2e30", "-3.5", "-3", "-0.02", "0", "0.02", "0.3", "2.99", "3", "3.01", "9999999", "1e7", "1.1e7", "2e30"]
            let values = try texts.map { try Self.read($0) }
            for (index, value) in values.enumerated() {
                #expect(value.operation.compare(value) == .equal && value.operation.order(value) == .equal)
                for other in values[(index + 1)...] {
                    #expect(value.operation.compare(other) == .less && other.operation.compare(value) == .greater)
                    #expect(value.operation.order(other) == .less && other.operation.order(value) == .greater)
                }
            }
            #expect(try Self.read("3.00").operation.compare(3) == .equal && Decimal.Format32(3).operation.compare(Self.read("3.00")) == .equal)
            #expect(try Self.read("3000").operation.compare(Self.read("3e3")) == .equal && Decimal.Format32.nan.operation.compare(3) == .unordered)
            #expect(Decimal.Format32.infinity.operation.compare(-.infinity) == .greater && (-Decimal.Format32.infinity).operation.compare(3) == .less)
            #expect(Decimal.Format32(3).operation.compare(-.infinity) == .greater)
        }

        @Test func `the total order puts a negative NaN first and a positive one last`() {
            let quiet = Decimal.Format32.nan(payload: Decimal.Payload(1))
            let more = Decimal.Format32.nan(payload: Decimal.Payload(2))
            let signaling = Decimal.Format32.signalingNaN
            let order: [Decimal.Format32] = [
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
            #expect(Decimal.Format32.zero().quantum == 0 && Decimal.Format32.zero(sign: .minus).quantum == 0)
            var buffer: [UInt8] = []
            Decimal.Format32.zero().text.render(appending: &buffer)
            #expect(String(decoding: buffer, as: UTF8.self) == "0")
        }

        @Test func `an integer that rounds past the greatest exponent is infinite`() {
            let greatest = Decimal.Format32(rounding: 9_999_999, exponent: 90, sign: .plus, sticky: false)
            #expect(greatest == .greatestFiniteMagnitude)
            #expect(Decimal.Format32(rounding: 9_999_999, exponent: 90, sign: .plus, sticky: true) == .greatestFiniteMagnitude)
            #expect(Decimal.Format32(rounding: 99_999_995, exponent: 89, sign: .minus, sticky: false) == -.infinity)
            #expect(Decimal.Format32(rounding: 99_999_985, exponent: 89, sign: .minus, sticky: false) == -greatest.nextDown)
        }

        @Test func `a quotient is inexact when anything is left over, and only then`() throws {
            var up = Decimal.Context.format32
            up.rounding = .up
            #expect(try Decimal.Format32(6).operation.divide(4, context: up) == Decimal.Outcome(value: Self.read("1.5"), status: .none))
            #expect(try Decimal.Format32(21).operation.divide(5_281_815, context: up) == Decimal.Outcome(value: Self.read("0.000003975907"), status: .inexact))
        }

        @Test func `a product past the greatest value is infinite with the sign of the product`() {
            let greatest = Decimal.Format32.greatestFiniteMagnitude
            #expect(greatest.operation.multiply(-10) == Decimal.Outcome(value: -.infinity, status: [.overflow, .inexact]))
            #expect(greatest.operation.add(greatest) == Decimal.Outcome(value: .infinity, status: [.overflow, .inexact]))
        }
    }
}
