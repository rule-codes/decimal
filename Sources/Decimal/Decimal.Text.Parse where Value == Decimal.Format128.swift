extension Decimal.Text.Parse where Value == Decimal.Format128 {

    public func callAsFunction(
        _ bytes: Span<UInt8>,
        context: Decimal.Context = .format128
    ) throws(Decimal.Error) -> Value {
        var reader = Decimal.Text<Value>.Reader(bytes)
        let sign = reader.sign()
        switch try reader.number(UInt128.self, sign: sign, context: context.held(to: .format128)) {
        case .infinite: return .infinity(sign: sign)
        case .nan: return sign == .minus ? Value.nan().negated : .nan()
        case .zero: return .zero(sign: sign)
        case .finite(let coefficient, let exponent): return .packed(sign: sign, exponent: exponent, coefficient: coefficient)
        }
    }

    public func callAsFunction(
        _ bytes: [UInt8],
        context: Decimal.Context = .format128
    ) throws(Decimal.Error) -> Value {
        return try self(bytes.span, context: context)
    }
}
