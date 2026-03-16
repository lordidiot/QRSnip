// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QRSnip",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "QRSnip",
            targets: ["QRSnip"]
        )
    ],
    targets: [
        .executableTarget(
            name: "QRSnip"
        )
    ]
)
