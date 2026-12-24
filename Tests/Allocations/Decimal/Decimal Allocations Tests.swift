#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Decimal
    import Testing

    extension Allocations {
        static let format32: Decimal.Format32 = 155
        static let format64: Decimal.Format64 = 155
        static let format128: Decimal.Format128 = 155
        static let digits: [UInt8] = Array("12.5".utf8)

        @Test
        func `Format32.round(_:) rounds in place`() {
            Self.record("Decimal.Format32.round(_:)", expected: 0) {
                var value = Self.format32
                value.round(.toNearestOrEven)
                Benchmark.consume(value)
            }
        }

        @Test
        func `Format32.encode(sign:exponent:coefficient:) packs the bits`() {
            Self.record("Decimal.Format32.encode(sign:exponent:coefficient:)", expected: 0) {
                Benchmark.consume(Decimal.Format32.encode(sign: .minus, exponent: Decimal.Exponent(-2), coefficient: 5))
            }
        }

        @Test
        func `Format32.init(sign:exponent:significand:) scales a value`() {
            Self.record("Decimal.Format32.init(sign:exponent:significand:)", expected: 0) {
                Benchmark.consume(Decimal.Format32(sign: .minus, exponent: 2, significand: Self.format32))
            }
        }

        @Test
        func `Format32.init(exactly:) converts an integer`() {
            Self.record("Decimal.Format32.init(exactly:)", expected: 0) {
                Benchmark.consume(Decimal.Format32(exactly: Int(7)))
            }
        }

        @Test
        func `Format64.round(_:) rounds in place`() {
            Self.record("Decimal.Format64.round(_:)", expected: 0) {
                var value = Self.format64
                value.round(.toNearestOrEven)
                Benchmark.consume(value)
            }
        }

        @Test
        func `Format64.encode(sign:exponent:coefficient:) packs the bits`() {
            Self.record("Decimal.Format64.encode(sign:exponent:coefficient:)", expected: 0) {
                Benchmark.consume(Decimal.Format64.encode(sign: .minus, exponent: Decimal.Exponent(-2), coefficient: 5))
            }
        }

        @Test
        func `Format64.init(sign:exponent:significand:) scales a value`() {
            Self.record("Decimal.Format64.init(sign:exponent:significand:)", expected: 0) {
                Benchmark.consume(Decimal.Format64(sign: .minus, exponent: 2, significand: Self.format64))
            }
        }

        @Test
        func `Format64.init(exactly:) converts an integer`() {
            Self.record("Decimal.Format64.init(exactly:)", expected: 0) {
                Benchmark.consume(Decimal.Format64(exactly: Int(7)))
            }
        }

        @Test
        func `Format128.greatestFiniteMagnitude encodes its bits`() {
            Self.record("Decimal.Format128.greatestFiniteMagnitude", expected: 0) {
                Benchmark.consume(Decimal.Format128.greatestFiniteMagnitude)
            }
        }

        @Test
        func `Format128.round(_:) rounds in place`() {
            Self.record("Decimal.Format128.round(_:)", expected: 0) {
                var value = Self.format128
                value.round(.toNearestOrEven)
                Benchmark.consume(value)
            }
        }

        @Test
        func `Format128.encode(sign:exponent:coefficient:) packs the bits`() {
            Self.record("Decimal.Format128.encode(sign:exponent:coefficient:)", expected: 0) {
                Benchmark.consume(Decimal.Format128.encode(sign: .minus, exponent: Decimal.Exponent(-2), coefficient: 5))
            }
        }

        @Test
        func `Format128.init(sign:exponent:significand:) scales a value`() {
            Self.record("Decimal.Format128.init(sign:exponent:significand:)", expected: 0) {
                Benchmark.consume(Decimal.Format128(sign: .minus, exponent: 2, significand: Self.format128))
            }
        }

        @Test
        func `Format128.init(exactly:) converts an integer`() {
            Self.record("Decimal.Format128.init(exactly:)", expected: 0) {
                Benchmark.consume(Decimal.Format128(exactly: Int(7)))
            }
        }

        @Test
        func `Operation.add(_:context:) of each format`() {
            Self.record("Decimal.Operation.add(_:context:)", expected: 0) {
                Benchmark.consume(Self.format32.operation.add(Self.format32))
                Benchmark.consume(Self.format64.operation.add(Self.format64))
                Benchmark.consume(Self.format128.operation.add(Self.format128))
            }
        }

        @Test
        func `Operation.add(_:trapping:) of each format`() {
            Self.record("Decimal.Operation.add(_:trapping:)", expected: 0) {
                do { Benchmark.consume(try Self.format32.operation.add(Self.format32, trapping: .format32)) } catch {}
                do { Benchmark.consume(try Self.format64.operation.add(Self.format64, trapping: .format64)) } catch {}
                do { Benchmark.consume(try Self.format128.operation.add(Self.format128, trapping: .format128)) } catch {}
            }
        }

        @Test
        func `Operation.divide(_:context:) of each format`() {
            Self.record("Decimal.Operation.divide(_:context:)", expected: 0) {
                Benchmark.consume(Self.format32.operation.divide(Self.format32))
                Benchmark.consume(Self.format64.operation.divide(Self.format64))
                Benchmark.consume(Self.format128.operation.divide(Self.format128))
            }
        }

        @Test
        func `Operation.divide(_:trapping:) of each format`() {
            Self.record("Decimal.Operation.divide(_:trapping:)", expected: 0) {
                do { Benchmark.consume(try Self.format32.operation.divide(Self.format32, trapping: .format32)) } catch {}
                do { Benchmark.consume(try Self.format64.operation.divide(Self.format64, trapping: .format64)) } catch {}
                do { Benchmark.consume(try Self.format128.operation.divide(Self.format128, trapping: .format128)) } catch {}
            }
        }

        @Test
        func `Operation.multiply(_:context:) of each format`() {
            Self.record("Decimal.Operation.multiply(_:context:)", expected: 0) {
                Benchmark.consume(Self.format32.operation.multiply(Self.format32))
                Benchmark.consume(Self.format64.operation.multiply(Self.format64))
                Benchmark.consume(Self.format128.operation.multiply(Self.format128))
            }
        }

        @Test
        func `Operation.multiply(_:trapping:) of each format`() {
            Self.record("Decimal.Operation.multiply(_:trapping:)", expected: 0) {
                do { Benchmark.consume(try Self.format32.operation.multiply(Self.format32, trapping: .format32)) } catch {}
                do { Benchmark.consume(try Self.format64.operation.multiply(Self.format64, trapping: .format64)) } catch {}
                do { Benchmark.consume(try Self.format128.operation.multiply(Self.format128, trapping: .format128)) } catch {}
            }
        }

        @Test
        func `Operation.fuse(_:_:context:) of each format`() {
            Self.record("Decimal.Operation.fuse(_:_:context:)", expected: 0) {
                Benchmark.consume(Self.format32.operation.fuse(Self.format32, Self.format32))
                Benchmark.consume(Self.format64.operation.fuse(Self.format64, Self.format64))
                Benchmark.consume(Self.format128.operation.fuse(Self.format128, Self.format128))
            }
        }

        @Test
        func `Operation.fuse(_:_:trapping:) of each format`() {
            Self.record("Decimal.Operation.fuse(_:_:trapping:)", expected: 0) {
                do { Benchmark.consume(try Self.format32.operation.fuse(Self.format32, Self.format32, trapping: .format32)) } catch {}
                do { Benchmark.consume(try Self.format64.operation.fuse(Self.format64, Self.format64, trapping: .format64)) } catch {}
                do { Benchmark.consume(try Self.format128.operation.fuse(Self.format128, Self.format128, trapping: .format128)) } catch {}
            }
        }

        @Test
        func `Operation.compare(_:) of each format`() {
            Self.record("Decimal.Operation.compare(_:)", expected: 0) {
                Benchmark.consume(Self.format32.operation.compare(Self.format32))
                Benchmark.consume(Self.format64.operation.compare(Self.format64))
                Benchmark.consume(Self.format128.operation.compare(Self.format128))
            }
        }

        @Test
        func `Operation.order(_:) of each format`() {
            Self.record("Decimal.Operation.order(_:)", expected: 0) {
                Benchmark.consume(Self.format32.operation.order(Self.format32))
                Benchmark.consume(Self.format64.operation.order(Self.format64))
                Benchmark.consume(Self.format128.operation.order(Self.format128))
            }
        }

        @Test
        func `Test.finite of each format`() {
            Self.record("Decimal.Test.finite", expected: 0) {
                Benchmark.consume(Self.format32.test.finite)
                Benchmark.consume(Self.format64.test.finite)
                Benchmark.consume(Self.format128.test.finite)
            }
        }

        @Test
        func `Test.infinite of each format`() {
            Self.record("Decimal.Test.infinite", expected: 0) {
                Benchmark.consume(Self.format32.test.infinite)
                Benchmark.consume(Self.format64.test.infinite)
                Benchmark.consume(Self.format128.test.infinite)
            }
        }

        @Test
        func `Test.nan of each format`() {
            Self.record("Decimal.Test.nan", expected: 0) {
                Benchmark.consume(Self.format32.test.nan)
                Benchmark.consume(Self.format64.test.nan)
                Benchmark.consume(Self.format128.test.nan)
            }
        }

        @Test
        func `Test.negative of each format`() {
            Self.record("Decimal.Test.negative", expected: 0) {
                Benchmark.consume(Self.format32.test.negative)
                Benchmark.consume(Self.format64.test.negative)
                Benchmark.consume(Self.format128.test.negative)
            }
        }

        @Test
        func `Test.normal of each format`() {
            Self.record("Decimal.Test.normal", expected: 0) {
                Benchmark.consume(Self.format32.test.normal)
                Benchmark.consume(Self.format64.test.normal)
                Benchmark.consume(Self.format128.test.normal)
            }
        }

        @Test
        func `Test.signaling of each format`() {
            Self.record("Decimal.Test.signaling", expected: 0) {
                Benchmark.consume(Self.format32.test.signaling)
                Benchmark.consume(Self.format64.test.signaling)
                Benchmark.consume(Self.format128.test.signaling)
            }
        }

        @Test
        func `Test.subnormal of each format`() {
            Self.record("Decimal.Test.subnormal", expected: 0) {
                Benchmark.consume(Self.format32.test.subnormal)
                Benchmark.consume(Self.format64.test.subnormal)
                Benchmark.consume(Self.format128.test.subnormal)
            }
        }

        @Test
        func `Test.zero of each format`() {
            Self.record("Decimal.Test.zero", expected: 0) {
                Benchmark.consume(Self.format32.test.zero)
                Benchmark.consume(Self.format64.test.zero)
                Benchmark.consume(Self.format128.test.zero)
            }
        }

        @Test
        func `Format32.text.render(appending:notation:) allocates only the new array`() {
            Self.record(
                "Decimal.Text.render(appending: inout [UInt8], notation: Decimal.Notation) where Value == Decimal.Format32",
                expected: 1
            ) {
                var buffer: [UInt8] = []
                Self.format32.text.render(appending: &buffer)
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Format64.text.render(appending:notation:) allocates only the new array`() {
            Self.record(
                "Decimal.Text.render(appending: inout [UInt8], notation: Decimal.Notation) where Value == Decimal.Format64",
                expected: 1
            ) {
                var buffer: [UInt8] = []
                Self.format64.text.render(appending: &buffer)
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Format128.text.render(appending:notation:) allocates only the new array`() {
            Self.record(
                "Decimal.Text.render(appending: inout [UInt8], notation: Decimal.Notation) where Value == Decimal.Format128",
                expected: 1
            ) {
                var buffer: [UInt8] = []
                Self.format128.text.render(appending: &buffer)
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Text.Parse.callAsFunction(_:context:) of each format`() {
            Self.record("Decimal.Text.Parse.callAsFunction(_:context:)", expected: 0) {
                do { Benchmark.consume(try Decimal.Format32.text(Self.digits)) } catch {}
                do { Benchmark.consume(try Decimal.Format64.text(Self.digits)) } catch {}
                do { Benchmark.consume(try Decimal.Format128.text(Self.digits)) } catch {}
            }
        }

        @Test
        func `Format32.text(_:context:) parses a span`() {
            Self.record(
                "Decimal.Text.Parse.callAsFunction(_: Span<UInt8>, context: Decimal.Context) where Value == Decimal.Format32",
                expected: 0
            ) {
                do { Benchmark.consume(try Decimal.Format32.text(Self.digits.span)) } catch {}
            }
        }

        @Test
        func `Format64.text(_:context:) parses a span`() {
            Self.record(
                "Decimal.Text.Parse.callAsFunction(_: Span<UInt8>, context: Decimal.Context) where Value == Decimal.Format64",
                expected: 0
            ) {
                do { Benchmark.consume(try Decimal.Format64.text(Self.digits.span)) } catch {}
            }
        }

        @Test
        func `Format128.text(_:context:) parses a span`() {
            Self.record(
                "Decimal.Text.Parse.callAsFunction(_: Span<UInt8>, context: Decimal.Context) where Value == Decimal.Format128",
                expected: 0
            ) {
                do { Benchmark.consume(try Decimal.Format128.text(Self.digits.span)) } catch {}
            }
        }
    }
#endif
