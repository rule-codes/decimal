import Product_Macro
public import Rounding

extension Decimal {
    @Memberwise
    public struct Context: Sendable, Hashable {

        public var precision: Precision

        public var rounding: Rounding::Rounding = .even

        public var traps: Status = .none

        public var clamp: Clamp = .none

        public var tininess: Tininess = .after

        public var exponent: Exponent.Bounds
    }
}

extension Decimal.Context {
    public static let format32 = Self(
        precision: .format32,
        exponent: Decimal.Format32.exponent
    )

    public static let format64 = Self(
        precision: .format64,
        exponent: Decimal.Format64.exponent
    )

    public static let format128 = Self(
        precision: .format128,
        exponent: Decimal.Format128.exponent
    )
}
