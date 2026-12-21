// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "qsvalpr",
    platforms: [
        .iOS("16.0")
    ],
    products: [
        .library(name: "qsvalpr", targets: ["qsvalpr"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "qsvalpr",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                "ALPRSDK",
            ]
        ),
        // The ALPR SDK, copied into this plugin from AlprSDK-iOS (tools/build_xcframework.sh).
        .binaryTarget(name: "ALPRSDK", path: "Frameworks/qsvalpr.xcframework"),
    ]
)
