extension Decimal.Text where Value: Decimal.Layout {

    func render<Coefficient: FixedWidthInteger & UnsignedInteger>(
        coefficient: Coefficient,
        exponent: Decimal.Exponent,
        notation: Decimal.Notation,
        appending buffer: inout [UInt8]
    ) {
        let classification = base.classification
        let room =
            switch notation {
            case .plain: abs(Int(exponent)) + 64
            case .scientific, .engineering: 64
            }
        Self.reserve(room, in: &buffer)

        if base.sign == .minus {
            buffer.append(UInt8(ascii: "-"))
        }
        switch classification {
        case .quiet, .signaling: buffer.append(contentsOf: "NaN".utf8)
        case .infinite: buffer.append(contentsOf: "Infinity".utf8)
        case .zero: buffer.append(UInt8(ascii: "0"))

        case .normal, .subnormal:
            let digits = String(coefficient).utf8
            switch notation {
            case .plain: Self.plain(digits, exponent: exponent, appending: &buffer)
            case .scientific: Self.scientific(digits, exponent: exponent, appending: &buffer)
            case .engineering: Self.engineering(digits, exponent: exponent, appending: &buffer)
            }
        }
    }

    private static func reserve(_ count: Int, in buffer: inout [UInt8]) {
        append(zeros: count, to: &buffer)
        buffer.removeLast(count)
    }

    private static func append(zeros count: Int, to buffer: inout [UInt8]) {
        guard count > 0 else {
            return
        }
        buffer.append(contentsOf: repeatElement(UInt8(ascii: "0"), count: count))
    }

    private static func plain(_ digits: String.UTF8View, exponent: Decimal.Exponent, appending buffer: inout [UInt8]) {
        let exponent = Int(exponent)
        let point = digits.count + exponent
        if exponent >= 0 {
            buffer.append(contentsOf: digits)
            append(zeros: exponent, to: &buffer)
        } else if point > 0 {
            buffer.append(contentsOf: digits.prefix(point))
            buffer.append(UInt8(ascii: "."))
            buffer.append(contentsOf: digits.dropFirst(point))
        } else {
            buffer.append(UInt8(ascii: "0"))
            buffer.append(UInt8(ascii: "."))
            append(zeros: -point, to: &buffer)
            buffer.append(contentsOf: digits)
        }
    }

    private static func scientific(_ digits: String.UTF8View, exponent: Decimal.Exponent, appending buffer: inout [UInt8]) {
        buffer.append(contentsOf: digits.prefix(1))
        if digits.count > 1 {
            buffer.append(UInt8(ascii: "."))
            buffer.append(contentsOf: digits.dropFirst())
        }
        append(exponent: Int(exponent) + digits.count - 1, to: &buffer)
    }

    private static func engineering(_ digits: String.UTF8View, exponent: Decimal.Exponent, appending buffer: inout [UInt8]) {
        let adjusted = Int(exponent) + digits.count - 1
        let shift = ((adjusted % 3) + 3) % 3
        let integers = shift + 1
        buffer.append(contentsOf: digits.prefix(integers))
        if digits.count > integers {
            buffer.append(UInt8(ascii: "."))
            buffer.append(contentsOf: digits.dropFirst(integers))
        } else {
            append(zeros: integers - digits.count, to: &buffer)
        }
        if adjusted != shift {
            append(exponent: adjusted - shift, to: &buffer)
        }
    }

    private static func append(exponent: Int, to buffer: inout [UInt8]) {
        buffer.append(UInt8(ascii: "E"))
        buffer.append(exponent < 0 ? UInt8(ascii: "-") : UInt8(ascii: "+"))
        buffer.append(contentsOf: String(exponent.magnitude).utf8)
    }
}
