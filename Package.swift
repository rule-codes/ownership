// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ownership",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Ownership", targets: ["Ownership"]),

        .library(name: "Ownership Foundation Integration", targets: ["Ownership Foundation Integration"]),
        .library(name: "Ownership Test Support", targets: ["Ownership Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/tagged",
            branch: "main"
        ),
    ],
    targets: [
        .target(
            name: "Ownership",
            dependencies: [
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions"),
                .product(name: "Tagged", package: "tagged"),
            ],
            path: "Sources/Ownership",
            swiftSettings: [
                .enableExperimentalFeature("BuiltinModule")
            ]
        ),

        .target(
            name: "Ownership Foundation Integration",
            dependencies: [
                .target(name: "Ownership")
            ],
            path: "Sources/Ownership Foundation Integration"
        ),
        .target(
            name: "Ownership Test Support",
            dependencies: [
                .target(name: "Ownership")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Ownership Tests",
            dependencies: [
                .target(name: "Ownership"),
                .product(name: "Tagged", package: "tagged"),
                .target(name: "Ownership Test Support"),
            ],
            path: "Tests/Ownership Tests"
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
