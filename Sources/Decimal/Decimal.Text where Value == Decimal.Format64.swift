extension Decimal.Text where Value == Decimal.Format64 {

    func render(
        into buffer: UnsafeMutableBufferPointer<UInt8>,
        notation: Decimal.Notation = .plain
    ) -> Int {
        let capacity = requiredCapacity(notation: notation)
        precondition(
            buffer.count >= capacity,
            "Decimal.Text.render(into:): buffer has \(buffer.count) bytes but this value needs at least \(capacity) bytes for notation \(notation)."
        )

        var offset = 0

        if base.sign == .minus {
            unsafe buffer[offset] = UInt8(ascii: "-")
            offset += 1
        }

        if base.test.nan {
            let nan: [UInt8] = [UInt8(ascii: "N"), UInt8(ascii: "a"), UInt8(ascii: "N")]
            for byte in nan {
                unsafe buffer[offset] = byte
                offset += 1
            }
            return offset
        }

        if base.test.infinite {
            let inf: [UInt8] = [
                UInt8(ascii: "I"), UInt8(ascii: "n"), UInt8(ascii: "f"), UInt8(ascii: "i"),
                UInt8(ascii: "n"), UInt8(ascii: "i"), UInt8(ascii: "t"), UInt8(ascii: "y"),
            ]
            for byte in inf {
                unsafe buffer[offset] = byte
                offset += 1
            }
            return offset
        }

        if base.test.zero {
            unsafe buffer[offset] = UInt8(ascii: "0")
            return offset + 1
        }

        let coefficient = base.coefficient
        let exponent = base.quantum

        let digits = String(coefficient).utf8

        let numDigits = digits.count
        let adjustedExponent = Int(exponent) + numDigits - 1

        switch notation {
        case .plain:

            if Int(exponent) >= 0 {

                for digit in digits {
                    unsafe buffer[offset] = digit
                    offset += 1
                }
                for _ in 0..<Int(exponent) {
                    unsafe buffer[offset] = UInt8(ascii: "0")
                    offset += 1
                }
            } else if Int(exponent) >= -numDigits + 1 {

                let decimalPos = numDigits + Int(exponent)
                for digit in digits.prefix(decimalPos) {
                    unsafe buffer[offset] = digit
                    offset += 1
                }
                unsafe buffer[offset] = UInt8(ascii: ".")
                offset += 1
                for digit in digits.dropFirst(decimalPos) {
                    unsafe buffer[offset] = digit
                    offset += 1
                }
            } else {

                unsafe buffer[offset] = UInt8(ascii: "0")
                offset += 1
                unsafe buffer[offset] = UInt8(ascii: ".")
                offset += 1
                for _ in 0..<(-Int(exponent) - numDigits) {
                    unsafe buffer[offset] = UInt8(ascii: "0")
                    offset += 1
                }
                for digit in digits {
                    unsafe buffer[offset] = digit
                    offset += 1
                }
            }

        case .scientific:

            for digit in digits.prefix(1) {
                unsafe buffer[offset] = digit
                offset += 1
            }
            if numDigits > 1 {
                unsafe buffer[offset] = UInt8(ascii: ".")
                offset += 1
                for digit in digits.dropFirst() {
                    unsafe buffer[offset] = digit
                    offset += 1
                }
            }
            unsafe buffer[offset] = UInt8(ascii: "E")
            offset += 1
            unsafe offset += writeExponent(adjustedExponent, to: buffer, at: offset)

        case .engineering:

            let engExp = adjustedExponent - ((adjustedExponent % 3) + 3) % 3
            let shift = adjustedExponent - engExp
            let intDigits = shift + 1

            for digit in digits.prefix(intDigits) {
                unsafe buffer[offset] = digit
                offset += 1
            }
            for _ in 0..<max(0, intDigits - numDigits) {
                unsafe buffer[offset] = UInt8(ascii: "0")
                offset += 1
            }
            if intDigits < numDigits {
                unsafe buffer[offset] = UInt8(ascii: ".")
                offset += 1
                for digit in digits.dropFirst(intDigits) {
                    unsafe buffer[offset] = digit
                    offset += 1
                }
            }
            if engExp != 0 {
                unsafe buffer[offset] = UInt8(ascii: "E")
                offset += 1
                unsafe offset += writeExponent(engExp, to: buffer, at: offset)
            }
        }

        return offset
    }

    @usableFromInline
    internal func writeExponent(
        _ exp: Int,
        to buffer: UnsafeMutableBufferPointer<UInt8>,
        at offset: Int
    ) -> Int {
        var off = offset
        if exp >= 0 {
            unsafe buffer[off] = UInt8(ascii: "+")
        } else {
            unsafe buffer[off] = UInt8(ascii: "-")
        }
        off += 1

        let count = Self.decimalDigitCount(exp)
        var temp = exp.magnitude
        for position in stride(from: off + count - 1, through: off, by: -1) {
            unsafe buffer[position] = UInt8(ascii: "0") + UInt8(temp % 10)
            temp /= 10
        }
        off += count
        return off - offset
    }

    public func render(
        appending buffer: inout [UInt8],
        notation: Decimal.Notation = .plain
    ) {

        let start = buffer.count
        let capacity = requiredCapacity(notation: notation)
        buffer.append(contentsOf: repeatElement(0, count: capacity))
        let count = buffer.withUnsafeMutableBufferPointer { whole in
            unsafe render(into: UnsafeMutableBufferPointer(rebasing: whole[start...]), notation: notation)
        }
        buffer.removeLast(capacity - count)
    }

    func requiredCapacity(notation: Decimal.Notation = .plain) -> Int {
        if base.test.nan {
            return 4
        }
        if base.test.infinite {
            return 9
        }
        if base.test.zero {
            return 2
        }

        let coefficient = base.coefficient
        let exponent = base.quantum
        let digitCount = String(coefficient).utf8.count

        return Self.requiredCapacity(
            numDigits: digitCount,
            exponent: Int(exponent),
            notation: notation
        )
    }

    @usableFromInline
    internal static func requiredCapacity(
        numDigits: Int,
        exponent: Int,
        notation: Decimal.Notation
    ) -> Int {
        let adjustedExponent = exponent + numDigits - 1

        let zeroRun = max(exponent, -exponent)
        let exponentDigits = decimalDigitCount(adjustedExponent)

        switch notation {
        case .plain:

            return 1 + 2 + numDigits + 1 + zeroRun

        case .scientific:

            return 1 + 1 + 1 + numDigits + 1 + 1 + exponentDigits

        case .engineering:

            return 1 + 3 + 1 + numDigits + 1 + 1 + exponentDigits
        }
    }

    @usableFromInline
    internal static func decimalDigitCount(_ value: Int) -> Int {
        var count = 1
        var remainder = value.magnitude / 10
        while remainder > 0 {
            count += 1
            remainder /= 10
        }
        return count
    }
}
