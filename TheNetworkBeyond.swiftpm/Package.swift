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
            displayVersion: "0.9 (prelaunch)",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .sparkle),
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
