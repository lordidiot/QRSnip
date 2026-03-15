// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QRRegionScanner",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "QRRegionScanner",
            targets: ["QRRegionScanner"]
        )
    ],
    targets: [
        .executableTarget(
            name: "QRRegionScanner"
        )
    ]
)
