// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "MugKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "MugKit", targets: ["MugKit"]),
    ],
    targets: [
        .target(name: "MugKit"),
        .testTarget(name: "MugKitTests", dependencies: ["MugKit"]),
    ]
)
