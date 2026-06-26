// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "EFillingBot",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "EFillingBot", targets: ["EFillingBot"])
    ],
    targets: [
        .executableTarget(
            name: "EFillingBot",
            path: "Sources/EFillingBot"
        )
    ]
)
