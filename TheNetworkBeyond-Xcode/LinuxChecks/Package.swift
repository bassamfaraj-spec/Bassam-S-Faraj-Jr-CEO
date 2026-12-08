// swift-tools-version: 6.0
//
//  Runs The Network Beyond's model tests on Linux (or any Mac, without Xcode):
//
//      cd TheNetworkBeyond-Xcode/LinuxChecks && swift test
//
//  Model and Tests are links to the real folders, so nothing is copied.
//  FanStoreTests (SwiftUI) are skipped here; Xcode runs them.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
import PackageDescription

let package = Package(
    name: "NetworkBeyondChecks",
    products: [.library(name: "NetworkBeyondKit", targets: ["NetworkBeyondKit"])],
    targets: [
        .target(name: "NetworkBeyondKit", path: "Model"),
        .testTarget(name: "ModelTests", dependencies: ["NetworkBeyondKit"], path: "Tests"),
    ]
)
