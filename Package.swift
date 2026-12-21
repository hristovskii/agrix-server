// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "agrix-server",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.29.0"),
    ],
    targets: [
        .executableTarget(
            name: "AgrixServer",
            dependencies: [.product(name: "Hummingbird", package: "hummingbird")],
            resources: [.copy("Resources/plantnet_identify.json"), .copy("Resources/plantnet_diseases.json")]
        ),
        .testTarget(
            name: "AgrixServerTests",
            dependencies: ["AgrixServer", .product(name: "HummingbirdTesting", package: "hummingbird")]
        ),
    ]
)
