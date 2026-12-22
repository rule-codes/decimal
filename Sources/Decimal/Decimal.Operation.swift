extension Decimal {
    public struct Operation<Value> {
        @usableFromInline
        let base: Value

        @usableFromInline
        internal init(_ base: Value) {
            self.base = base
        }
    }
}

extension Decimal.Operation: Sendable where Value: Sendable {}

extension Decimal.Operation: Swift.Equatable where Value: Swift.Equatable {}
extension Decimal.Operation: Swift.Hashable where Value: Swift.Hashable {}
