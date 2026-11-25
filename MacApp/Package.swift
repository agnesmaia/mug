// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Mug",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(path: "../MugKit"),
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
    ],
    targets: [
        .executableTarget(
            name: "Mug",
            dependencies: [
                .product(name: "MugKit", package: "MugKit"),
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
            ]
        ),
    ]
)
