// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RulesManager",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "RulesManager",
            targets: ["RulesManager"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "RulesManager",
            dependencies: [],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "RulesManagerTests",
            dependencies: ["RulesManager"],
            resources: [
                .copy("Fixtures")
            ],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency")
            ]
        )
    ]
)

