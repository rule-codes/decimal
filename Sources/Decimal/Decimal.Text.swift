extension Decimal {

    public struct Text<Value> {
        @usableFromInline
        let base: Value

        @usableFromInline
        internal init(_ base: Value) {
            self.base = base
        }
    }
}

extension Decimal.Text: Sendable where Value: Sendable {}

extension Decimal.Text: Swift.Equatable where Value: Swift.Equatable {}
extension Decimal.Text: Swift.Hashable where Value: Swift.Hashable {}
