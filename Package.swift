// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RemOut",
    platforms: [.macOS(.v26)],
    targets: [
        // Pure logic: no AppKit or Carbon, which keeps it fully unit-testable.
        .target(name: "RemOutCore"),
        .executableTarget(
            name: "RemOut",
            dependencies: ["RemOutCore"],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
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
