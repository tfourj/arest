// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "arest",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "arest", targets: ["arest"])
    ],
    targets: [
        .executableTarget(name: "arest")
    ]
)
