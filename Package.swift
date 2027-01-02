// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "decimal",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Decimal", targets: ["Decimal"]),
        .library(name: "Decimal Test Support", targets: ["Decimal Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/rounding", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
    ],
    targets: [
        .target(
            name: "Decimal",
            dependencies: [
                .product(name: "Rounding", package: "rounding"),
                .product(name: "Product Macro", package: "product"),
            ],
            path: "Sources/Decimal"
        ),
        .target(
            name: "Decimal Test Support",
            dependencies: [.target(name: "Decimal")],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Decimal Tests",
            dependencies: [
                .target(name: "Decimal"),
                .target(name: "Decimal Test Support"),
                .product(name: "Rounding", package: "rounding"),
            ],
            path: "Tests/Decimal Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
