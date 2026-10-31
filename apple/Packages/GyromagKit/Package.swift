// swift-tools-version: 6.0
import PackageDescription

// The engine, with no UI and no Core Motion in it: the car frame, finding forward, the fused
// speed, launch and braking timing, the drive record and its store. `swift test` runs on macOS;
// nothing here needs a phone.
let package = Package(
    name: "GyromagKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "GyromagKit", targets: ["GyromagKit"])],
    targets: [
        .target(name: "GyromagKit"),
        .testTarget(name: "GyromagKitTests", dependencies: ["GyromagKit"])
    ],
    swiftLanguageModes: [.v5]
)
