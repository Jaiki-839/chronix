// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ChronixNative",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ChronixNative",
            type: .static,
            targets: ["ChronixNative"]
        ),
        .library(
            name: "ChronixNativeDynamic",
            type: .dynamic,
            targets: ["ChronixNative"]
        ),
        .executable(
            name: "ChronixDesktop",
            targets: ["ChronixDesktopApp"]
        )
    ],
    targets: [
        .target(
            name: "ChronixNative",
            path: "Sources/ChronixNative",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("ImageIO"),
                .linkedFramework("IOKit"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("UniformTypeIdentifiers"),
                .linkedFramework("Foundation")
            ]
        ),
        .executableTarget(
            name: "ChronixDesktopApp",
            dependencies: ["ChronixNative"],
            path: "Sources/ChronixDesktopApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("ImageIO"),
                .linkedFramework("IOKit"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("UniformTypeIdentifiers"),
                .linkedFramework("Foundation")
            ]
        ),
        .testTarget(
            name: "ChronixNativeTests",
            dependencies: ["ChronixNative"],
            path: "Tests/ChronixNativeTests"
        )
    ]
)
