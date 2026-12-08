// swift-tools-version: 5.9

// The Network Beyond — app package.
// Opens directly in Swift Playgrounds (iPad / Mac) and in Xcode 15+ (File > Open, pick this folder).
// © 2026 Bassam S Faraj Jr. All rights reserved.

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "The Network Beyond",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "The Network Beyond",
            targets: ["AppModule"],
            bundleIdentifier: "com.phoenixhovan.thenetworkbeyond",
            teamIdentifier: "M86Q5S763K", // Apple Development: Bassam Faraj
            // App Store Connect accepts only numbers here, such as 0.9 or 1.0.
            displayVersion: "0.9",
            // Raise this for every upload made from Swift Playgrounds or Xcode by hand.
            // Xcode Cloud numbers its own builds (see TheNetworkBeyond-Xcode/LAB.md).
            bundleVersion: "1",
            // Temporary icon in Sources/Assets.xcassets until the final brand art is ready.
            appIcon: .asset("AppIcon"),
            accentColor: .presetColor(.orange),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            appCategory: .entertainment
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "Sources"
        )
    ]
)
