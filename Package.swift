// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RemOut",
    platforms: [.macOS(.v26)],
    targets: [
        // Чистая логика: без AppKit/Carbon, полностью покрыта unit-тестами.
        .target(name: "RemOutCore"),
        // Тонкие адаптеры над системой и UI меню.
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
    ]
)
