extension Decimal {

    public struct Test<Value> {
        @usableFromInline
        let base: Value

        @usableFromInline
        internal init(_ base: Value) {
            self.base = base
        }
    }
}

extension Decimal.Test: Swift::Sendable where Value: Swift::Sendable {}

extension Decimal.Layout {

    public var test: Decimal.Test<Self> {
        Decimal.Test(self)
    }
}

extension Decimal.Test where Value: Decimal.Layout {

    public var nan: Bool {
        let c = base.classification
        return c == .quiet || c == .signaling
    }

    public var signaling: Bool {
        base.classification == .signaling
    }

    public var infinite: Bool {
        base.classification == .infinite
    }

    public var finite: Bool {
        switch base.classification {
        case .quiet, .signaling, .infinite: false
        case .zero, .subnormal, .normal: true
        }
    }

    public var zero: Bool {
        base.classification == .zero
    }

    public var negative: Bool {
        base.sign == .minus
    }

    public var normal: Bool {
        base.classification == .normal
    }

    public var subnormal: Bool {
        base.classification == .subnormal
    }
}

extension Decimal.Test: Swift.Equatable where Value: Swift.Equatable {}
extension Decimal.Test: Swift.Hashable where Value: Swift.Hashable {}
