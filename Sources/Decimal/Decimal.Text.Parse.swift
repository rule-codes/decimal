extension Decimal.Text {

    public struct Parse {
        @usableFromInline
        internal init() {}
    }
}

extension Decimal.Text.Parse: Sendable {}

extension Decimal.Text.Parse: Swift.Equatable where Value: Swift.Equatable {}
extension Decimal.Text.Parse: Swift.Hashable where Value: Swift.Hashable {}
