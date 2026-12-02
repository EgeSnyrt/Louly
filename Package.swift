// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Louly",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Louly", targets: ["iPet"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1")
    ],
    targets: [
        .target(name: "LoulyCore"),
        .executableTarget(
            name: "iPet",
            dependencies: [.product(name: "Sparkle", package: "Sparkle"), "LoulyCore"],
            resources: [.process("Resources")],
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
            ]
        ),
        .testTarget(name: "LoulyCoreTests", dependencies: ["LoulyCore"])
    ]
)
