// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RemOut",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.8.0"),
    ],
    targets: [
        // Pure logic: no AppKit or Carbon, which keeps it fully unit-testable.
        .target(name: "RemOutCore"),
        .executableTarget(
            name: "RemOut",
            dependencies: [
                "RemOutCore",
                .product(name: "Sparkle", package: "Sparkle"),
            ],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
                // SwiftPM does not add this for a hand-built .app; bundle.sh puts Sparkle.framework in Contents/Frameworks.
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"]),
            ]
        ),
        .testTarget(
            name: "RemOutCoreTests",
            dependencies: ["RemOutCore"]
        ),
        // Covers the system adapters, which UI tests never reach because they run with fakes.
        .testTarget(
            name: "RemOutTests",
            dependencies: ["RemOut", "RemOutCore"]
        ),
    ]
)
