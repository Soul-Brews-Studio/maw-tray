// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "MawTray",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "MawTray", targets: ["MawTray"])],
    targets: [
        .executableTarget(name: "MawTray"),
    ],
    swiftLanguageModes: [.v6]
)
