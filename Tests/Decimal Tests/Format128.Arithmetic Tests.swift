import Rounding
import Testing

@testable import Decimal

extension `Decimal.Format128 Tests`.Test {
    @Suite struct `Edge Case` {

        @Test func `division scales a short dividend without overflowing`() {
            let half = Decimal.Format128(integerLiteral: 3).operation.divide(2)
            #expect(half.value == Decimal.Format128.encode(sign: .plus, exponent: Decimal.Exponent(-1), coefficient: 15))
            #expect(!half.status.contains(.inexact))
            let third = Decimal.Format128(integerLiteral: 1).operation.divide(3)
            #expect(
                third.value
                    == Decimal.Format128.encode(
                        sign: .plus,
                        exponent: Decimal.Exponent(-34),
                        coefficient: 3_333_333_333_333_333_333_333_333_333_333_333
                    )
            )
            #expect(third.status.contains(.inexact))
        }

        @Test func `addition does not overflow coefficient scaling at large exponent difference`() throws {

            let a = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let b = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(-70),
                    coefficient: 1
                )
            )
            let result = a.operation.add(b)
            #expect(!result.value.test.nan)
        }

        @Test
        func
            `fuse does not silently combine unaligned coefficients when exponent difference exceeds old cutoff`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(-100),
                    coefficient: 1
                )
            )
            let result = x.operation.fuse(y, z)
            #expect(
                result.value
                    == Decimal.Format128.encode(
                        sign: .plus,
                        exponent: Decimal.Exponent(0),
                        coefficient: 1
                    )
            )
        }

        @Test
        func
            `addition computes the exact sum within the guard-digit window instead of dropping a still-significant operand`() throws
        {

            let a = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            let b = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(5),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            let result = a.operation.add(b)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(6),
                    coefficient: 1_000_010_000_000_000_000_000_000_000_000_000
                )
            )
            #expect(result.value != b)
            #expect(result.value == expected)
            #expect(result.status.contains(.inexact))
        }

        @Test
        func
            `addition beyond the guard-digit window folds the discarded operand into the rounding decision as sticky`() throws
        {

            let a = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let b = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(-40),
                    coefficient: 1
                )
            )
            let result = a.operation.add(b)
            #expect(result.value == a)
            #expect(result.status.contains(.inexact))
        }

        @Test
        func
            `fuse computes the exact sum within the guard-digit window instead of dropping a still-significant operand`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(5),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            let result = x.operation.fuse(y, z)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(6),
                    coefficient: 1_000_010_000_000_000_000_000_000_000_000_000
                )
            )
            #expect(result.value != z)
            #expect(result.value == expected)
            #expect(result.status.contains(.inexact))
        }

        @Test
        func
            `addition still computes the exact sum when the near operand has fewer digits than the fixed guard window assumed`() throws
        {

            let a = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 5_000_000_000_000_000_000_000_000_000_000_000
                )
            )
            let b = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(36),
                    coefficient: 1
                )
            )
            let result = a.operation.add(b)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(3),
                    coefficient: 1_005_000_000_000_000_000_000_000_000_000_000
                )
            )
            #expect(result.value != b)
            #expect(result.value == expected)
            #expect(!result.status.contains(.inexact))
        }

        @Test
        func
            `fuse still computes the exact sum when the product has fewer digits than the fixed guard window assumed`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(-50),
                    coefficient: 5_000_000_000_000_000_000_000_000_000_000_000
                )
            )
            let result = x.operation.fuse(y, z)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(-33),
                    coefficient: 1_000_000_000_000_000_050_000_000_000_000_000
                )
            )
            #expect(result.value != x)
            #expect(result.value == expected)
            #expect(!result.status.contains(.inexact))
        }

        @Test
        func
            `fuse rounds a same-sign near tie in the product's own digits correctly when z is not negligible`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1_698_729_580_379_692_341
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 2_071_386_661_409_561_673
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(-19),
                    coefficient: 88_215_156_206_619_817_185
                )
            )
            let result = x.operation.fuse(y, z)
            let wrongPreFix = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(3),
                    coefficient: 3_518_725_794_140_356_559_346_158_171_405_246
                )
            )
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(3),
                    coefficient: 3_518_725_794_140_356_559_346_158_171_405_247
                )
            )
            #expect(result.value != wrongPreFix)
            #expect(result.value == expected)
        }

        @Test
        func
            `fuse rounds an exact tie in the product's own digits toward the correct side when z is opposite sign`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 4_000_000_000_000_000_000_000_000_000_000_001
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 5
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .minus,
                    exponent: Decimal.Exponent(-2),
                    coefficient: 1
                )
            )
            let result = x.operation.fuse(y, z)
            let wrongPreFix = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(1),
                    coefficient: 2_000_000_000_000_000_000_000_000_000_000_001
                )
            )
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(1),
                    coefficient: 2_000_000_000_000_000_000_000_000_000_000_000
                )
            )
            #expect(result.value != wrongPreFix)
            #expect(result.value == expected)
        }

        @Test
        func
            `addition does not drop a still-significant operand across an opposite-sign borrow through a power-of-ten leading digit`() throws
        {

            let a = try #require(
                Decimal.Format128.encode(
                    sign: .minus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 6
                )
            )
            let b = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(35),
                    coefficient: 1
                )
            )
            let result = a.operation.add(b)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(1),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            #expect(result.value != b)
            #expect(result.value == expected)
            #expect(result.status.contains(.inexact))
        }

        @Test
        func
            `fuse does not drop a still-significant addend across an opposite-sign borrow when the product is a power of ten`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(35),
                    coefficient: 1
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 1
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .minus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 6
                )
            )
            let result = x.operation.fuse(y, z)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(1),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            #expect(result.value != x)
            #expect(result.value == expected)
            #expect(result.status.contains(.inexact))
        }

        @Test
        func
            `fuse computes the exact sum without trapping at the new threshold's worst-case 74-digit Wide span`() throws
        {

            let x = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 9_999_999_999_999_999_999_999_999_999_999_999
                )
            )
            let y = try #require(
                Decimal.Format128.encode(
                    sign: .plus,
                    exponent: Decimal.Exponent(0),
                    coefficient: 34_028
                )
            )
            let z = try #require(
                Decimal.Format128.encode(
                    sign: .minus,
                    exponent: Decimal.Exponent(73),
                    coefficient: 1
                )
            )
            let result = x.operation.fuse(y, z)
            let expected = try #require(
                Decimal.Format128.encode(
                    sign: .minus,
                    exponent: Decimal.Exponent(40),
                    coefficient: 1_000_000_000_000_000_000_000_000_000_000_000
                )
            )
            #expect(result.value.quantum == Decimal.Exponent(40))
            #expect(result.value == expected)
            #expect(result.status.contains(.inexact))
        }
    }
}

extension `Decimal.Format128 Tests`.Test {
    @Suite struct `Wide Product` {

        static let largest: UInt128 = 9_999_999_999_999_999_999_999_999_999_999_999

        @Test func `multiplying two 34-digit coefficients rounds the full product`() throws {
            let a = try #require(Decimal.Format128.encode(sign: .plus, exponent: 0, coefficient: Self.largest))
            let result = a.operation.multiply(a)
            #expect(result.value == Decimal.Format128.encode(sign: .plus, exponent: 34, coefficient: Self.largest - 1))
            #expect(result.status == .inexact)
        }

        @Test func `fusing two 34-digit coefficients rounds the full product plus the addend`() throws {
            let a = try #require(Decimal.Format128.encode(sign: .plus, exponent: 0, coefficient: Self.largest))
            let one = try #require(Decimal.Format128.encode(sign: .plus, exponent: 0, coefficient: 1))
            let result = a.operation.fuse(a, one)
            #expect(result.value == Decimal.Format128.encode(sign: .plus, exponent: 34, coefficient: Self.largest - 1))
            #expect(result.status == .inexact)
        }
    }
}

extension `Decimal.Format128 Tests`.Test {
    @Suite struct `Overflow And Underflow` {

        @Test func `overflow toward zero gives the greatest finite value`() {
            var context = Decimal.Context.format128
            context.rounding = .zero
            let result = Decimal.Format128.greatestFiniteMagnitude.operation.multiply(10, context: context)
            #expect(result.value == .greatestFiniteMagnitude)
            #expect(result.status == [.overflow, .inexact])
        }

        @Test func `overflow to nearest gives infinity`() {
            let result = Decimal.Format128.greatestFiniteMagnitude.operation.multiply(10)
            #expect(result.value == .infinity)
            #expect(result.status == [.overflow, .inexact])
        }

        @Test func `a product below the least exponent rounds to a subnormal`() throws {
            let tiny = try #require(Decimal.Format128.encode(sign: .plus, exponent: -6176, coefficient: 15))
            let tenth = try #require(Decimal.Format128.encode(sign: .plus, exponent: -1, coefficient: 1))
            let result = tiny.operation.multiply(tenth)
            #expect(result.value == Decimal.Format128.encode(sign: .plus, exponent: -6176, coefficient: 2))
            #expect(result.status == [.underflow, .inexact])
        }

        @Test func `a quotient below the least exponent rounds to a subnormal`() throws {
            let tiny = try #require(Decimal.Format128.encode(sign: .plus, exponent: -6176, coefficient: 3))
            let result = tiny.operation.divide(2)
            #expect(result.value == Decimal.Format128.encode(sign: .plus, exponent: -6176, coefficient: 2))
            #expect(result.status == [.underflow, .inexact])
        }
    }
}
