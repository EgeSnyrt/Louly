// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "iPet",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "iPet", targets: ["iPet"])
    ],
    targets: [
        .executableTarget(name: "iPet", resources: [.process("Resources")])
    ]
)
