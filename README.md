# decimal

Use this package when you need IEEE 754 decimal floating point: values such as money or measurements that must round in base ten and that need the standard rounding, flags and special values.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/decimal", branch: "main")`
- `.product(name: "Decimal", package: "decimal")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Decimal` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Decimal

- `Decimal` (enum)
- `Decimal.Clamp` (enum)
- `Decimal.Class` (enum)
- `Decimal.Compare` (enum)
- `Decimal.Context` (struct)
- `Decimal.Error` (enum)
- `Decimal.Exponent` (struct)
- `Decimal.Exponent.Bounds` (struct)
- `Decimal.Exponent.Format128` (enum)
- `Decimal.Exponent.Format32` (enum)
- `Decimal.Exponent.Format64` (enum)
- `Decimal.Flag` (enum)
- `Decimal.Format128` (struct)
- `Decimal.Format128.Exponent` (typealias)
- `Decimal.Format128.Magnitude` (typealias)
- `Decimal.Format32` (struct)
- `Decimal.Format32.Exponent` (typealias)
- `Decimal.Format32.Magnitude` (typealias)
- `Decimal.Format64` (struct)
- `Decimal.Format64.Exponent` (typealias)
- `Decimal.Format64.Magnitude` (typealias)
- `Decimal.Layout` (protocol)
- `Decimal.Notation` (enum)
- `Decimal.Operation` (struct)
- `Decimal.Outcome` (struct)
- `Decimal.Payload` (struct)
- `Decimal.Precision` (struct)
- `Decimal.Signal` (enum)
- `Decimal.Status` (struct)
- `Decimal.Test` (struct)
- `Decimal.Text` (struct)
- `Decimal.Text.Parse` (struct)
- `Decimal.Tininess` (enum)
- `Decimal.Trap` (struct)
