public import Rounding

extension Decimal {
    public struct Context: Sendable, Hashable {

        public var precision: Precision

        public var rounding: Rounding::Rounding

        public var traps: Status

        public var clamp: Clamp

        public var tininess: Tininess

        /// The least and greatest quantum exponent a result may take.
        public var exponent: Exponent.Bounds

        public init(
            precision: Precision,
            rounding: Rounding::Rounding = .even,
            traps: Status = .none,
            clamp: Clamp = .none,
            tininess: Tininess = .after,
            exponent: Exponent.Bounds
        ) {
            self.precision = precision
            self.rounding = rounding
            self.traps = traps
            self.clamp = clamp
            self.tininess = tininess
            self.exponent = exponent
        }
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
