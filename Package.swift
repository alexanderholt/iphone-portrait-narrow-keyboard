// swift-tools-version:5.9
// Only used to run the logic tests from the command line (`swift test`).
// To build the app, open CenteredKeyboard.xcodeproj.
import PackageDescription

let package = Package(
    name: "Core",
    targets: [
        .target(name: "Core", path: "Core"),
        .testTarget(name: "CoreTests", dependencies: ["Core"], path: "Tests/CoreTests"),
    ]
)
