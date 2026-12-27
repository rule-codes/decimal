import Rounding
import Testing

@testable import Decimal

@Suite struct `Decimal.Coefficient Tests` {

    typealias Wide = Decimal.Coefficient.Wide

    static let values: [UInt128] = [0, 1, 9, 10, 99, 100, UInt128(UInt64.max), UInt128(UInt64.max) + 1, .max / 10, .max - 1, .max]

    static let wides: [Wide] = values.flatMap { high in values.map { Wide(high: high, low: $0) } }

    @Test func `a coefficient has as many digits as its text`() {
        for value in Self.values {
            #expect(Decimal.Coefficient.digitCount(value) == (value == 0 ? 0 : String(value).count))
        }
        #expect(Decimal.Coefficient.digitCount(UInt64.max) == 20)
        #expect(Decimal.Coefficient.digitCount(UInt32.max) == 10)
        #expect(Wide(high: .max, low: .max).digitCount == 78)
    }

    @Test func `a tenth and its remainder give the value back`() {
        for value in Self.wides {
            let (quotient, remainder) = value.dividedBy10()
            #expect(remainder < 10)
            #expect(quotient.multipliedBy10().adding(Wide(remainder)) == value)
        }
    }

    @Test func `a quotient and its remainder give the value back`() throws {
        for value in Self.wides {
            for divisor in Self.values.dropFirst() {
                let (quotient, remainder) = try #require(value.divided(by: divisor))
                let low = Wide(quotient.low.multipliedFullWidth(by: divisor))
                #expect(remainder < divisor)
                #expect(Wide(high: low.high + quotient.high * divisor, low: low.low).adding(Wide(remainder)) == value)
            }
            #expect(value.divided(by: 0) == nil)
        }
        #expect(Wide(high: 7, low: 0).narrowed(by: 7) == nil)
    }

    @Test func `the distance of two values is the same from both sides`() {
        for value in Self.wides {
            #expect(value.distance(to: value).isZero)
            #expect(value.distance(to: Wide(0)) == value && Wide(0).distance(to: value) == value)
        }
        #expect(Wide(high: 1, low: 0).distance(to: Wide(1)) == Wide(.max))
    }

    @Test func `the largest values of 76 digits add up without a loss`() {
        let nines = Wide.multiplied(Wide(1), byPowerOf10: 76).distance(to: Wide(1))
        #expect(nines.digitCount == 76)
        #expect(nines.adding(nines).adding(Wide(2)) == Wide.multiplied(Wide(2), byPowerOf10: 76))
    }

    @Test func `a sum takes the sign of the larger value`() {
        let ten = (sign: FloatingPointSign.plus, coefficient: Wide(1), exponent: 1 as Decimal.Exponent)
        let less = (sign: FloatingPointSign.minus, coefficient: Wide(25), exponent: 0 as Decimal.Exponent)
        #expect(Wide.sum(ten, less) == (.minus, Wide(15), 0, false))
        #expect(Wide.sum(less, ten) == (.minus, Wide(15), 0, false))
        #expect(Wide.sum(less, less) == (.minus, Wide(50), 0, false))
    }

    @Test func `a square root is the largest integer whose square fits`() {
        for value in Self.wides {
            let root = value.squareRoot()
            #expect(Wide(root.multipliedFullWidth(by: root)) <= value)
            if root < .max {
                #expect(Wide((root + 1).multipliedFullWidth(by: root + 1)) > value)
            }
        }
        for root in Self.values.dropFirst() {
            let square = Wide(root.multipliedFullWidth(by: root))
            #expect(square.squareRoot() == root)
            #expect(square.distance(to: Wide(1)).squareRoot() == root - 1)
        }
    }

    @Test func `dropped digits compare to a half`() {
        let cases: [(UInt32, Int, Bool, UInt32, Order.Comparison?)] = [
            (120, 1, false, 12, nil), (120, 1, true, 12, .less), (124, 1, false, 12, .less), (125, 1, false, 12, .equal),
            (125, 1, true, 12, .greater), (126, 1, false, 12, .greater), (1250, 2, false, 12, .equal),
            (1251, 2, false, 12, .greater), (1201, 2, false, 12, .less), (99, 2, false, 0, .greater), (99, 3, false, 0, .less), (50, 9, false, 0, .less),
            (0, 5, false, 0, nil), (7, 0, false, 7, nil), (7, 0, true, 7, .less), (7, -1, false, 7, nil),
        ]
        for (value, count, sticky, quotient, fraction) in cases {
            #expect(Decimal.Coefficient.dropping(count, from: value, sticky: sticky) == (quotient, fraction))
            #expect(Wide(UInt128(value)).droppingDigits(count, sticky: sticky) == (Wide(UInt128(quotient)), fraction))
        }
    }

    @Test func `digits dropped from the high half count in the fraction`() {
        for count in [38, 40, 45] {
            let value = Wide.multiplied(Wide(125), byPowerOf10: count - 1)
            #expect(value.high != 0)
            #expect(value.droppingDigits(count, sticky: false) == (Wide(12), .equal))
            #expect(value.droppingDigits(count, sticky: true) == (Wide(12), .greater))
            #expect(value.adding(Wide(1)).droppingDigits(count, sticky: false) == (Wide(12), .greater))
            #expect(value.distance(to: Wide(1)).droppingDigits(count, sticky: false) == (Wide(12), .less))
        }
        let large = Wide.multiplied(Wide(15), byPowerOf10: 60)
        let tenth = Wide.multiplied(Wide(15), byPowerOf10: 59)
        #expect(large.droppingDigits(1, sticky: false) == (tenth, nil))
        #expect(large.adding(Wide(5)).droppingDigits(1, sticky: false) == (tenth, .equal))
    }

    @Test func `a coefficient of nines rounds up to a one with a higher exponent`() {
        func rounded(_ coefficient: UInt64) -> (coefficient: UInt64, exponent: Decimal.Exponent, status: Decimal.Status) {
            Decimal.Coefficient.round(coefficient: coefficient, exponent: 3, sign: .plus, rounding: .even, precision: .format32)
        }
        #expect(rounded(9_999_999) == (9_999_999, 3, .none))
        #expect(rounded(99_999_995) == (1_000_000, 5, .inexact))
        #expect(rounded(99_999_985) == (9_999_998, 4, .inexact))
        #expect(rounded(12_345_670) == (1_234_567, 4, .none))
        #expect(rounded(12_345_695) == (1_234_570, 4, .inexact))
    }

    @Test func `the largest coefficient of a precision is all nines`() throws {
        for digits in 1...34 {
            let precision = try #require(Decimal.Precision(rawValue: digits))
            #expect(Decimal.Coefficient.greatestCoefficient(precision: precision).description == String(repeating: "9", count: digits))
        }
    }

    @Test func `far exponents fit a format without a crash`() {
        let least = Decimal.Exponent(rawValue: .min)
        let greatest = Decimal.Exponent(rawValue: .max)
        let context = Decimal.Context.format64
        #expect(Decimal.Coefficient.fit(coefficient: Wide(1), exponent: least, sign: .plus, context: context) == (.finite(coefficient: 0, exponent: context.exponent.min), [.inexact, .underflow]))
        #expect(Decimal.Coefficient.fit(coefficient: Wide(1), exponent: greatest, sign: .plus, context: context) == (.infinite, [.inexact, .overflow]))
        #expect(least - 1 == least && greatest + 1 == greatest)
        #expect(least + greatest == -1)
    }

    @Test func `an exact multiple is given up to the largest value of the type`() {
        #expect(Decimal.Coefficient.multiplied(exactly: 184_467_440_737_095_516 as UInt64, byPowerOf10: 2) == 18_446_744_073_709_551_600)
        #expect(Decimal.Coefficient.multiplied(exactly: 184_467_440_737_095_517 as UInt64, byPowerOf10: 2) == nil)
        #expect(Decimal.Coefficient.multiplied(exactly: 7 as UInt64, byPowerOf10: 0) == 7 && Decimal.Coefficient.multiplied(exactly: 7 as UInt64, byPowerOf10: -1) == 7)
        #expect(Decimal.Coefficient.multiplied(9_999_999_999_999_999 as UInt128, byPowerOf10: 18) == 9_999_999_999_999_999_000_000_000_000_000_000)
        #expect(Decimal.Coefficient.multiplied(7 as UInt64, byPowerOf10: -1) == 7)
    }

    @Test func `an integer narrows to its leading digits and says whether a digit was lost`() {
        #expect(Decimal.Coefficient.narrowed(UInt64.max, to: UInt64.self) == (UInt64.max, 0, false))
        #expect(Decimal.Coefficient.narrowed(UInt128(UInt64.max) + 1, to: UInt64.self) == (1_844_674_407_370_955_161, 1, true))
        #expect(Decimal.Coefficient.narrowed(UInt128(UInt64.max) * 10, to: UInt64.self) == (UInt64.max, 1, false))
        #expect(Decimal.Coefficient.narrowed(200 as UInt8, to: UInt64.self) == (200, 0, false))
    }
}
