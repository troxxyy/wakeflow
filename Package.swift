// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Wakeflow",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Wakeflow",
            path: "Sources/Wakeflow",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("IOKit"),
                .linkedFramework("Foundation"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "WakeflowTests",
            dependencies: [],
            path: "Tests/WakeflowTests",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Foundation"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
    ]
)
