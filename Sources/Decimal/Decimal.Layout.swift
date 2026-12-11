extension Decimal {

    public protocol Layout: Sendable, Hashable {

        static var precision: Precision { get }

        static var exponent: Exponent.Bounds { get }

        static var bias: Int { get }

        var classification: Class { get }

        var sign: FloatingPointSign { get }
    }
}
