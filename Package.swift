// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AuraBar",
    defaultLocalization: "zh-Hans",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AuraBar", targets: ["AuraBar"])
    ],
    targets: [
        .executableTarget(
            name: "AuraBar",
            path: "Sources/AuraBar",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AudioToolbox")
            ]
        ),
        .testTarget(
            name: "AuraBarTests",
            dependencies: ["AuraBar"],
            path: "Tests/AuraBarTests"
        )
    ]
)
