// swift-tools-version: 6.0
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import PackageDescription

let package = Package(
    name: "ExecutiveWorkflowCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "ExecutiveWorkflowCore", targets: ["Bassam_S_Faraj_Jr_CEO"]),
        .library(name: "NetworkBeyondKit", targets: ["NetworkBeyondKit"]),
        .executable(name: "bsfj-studio", targets: ["BassamStudio"]),
    ],
    targets: [
        .target(
            name: "Bassam_S_Faraj_Jr_CEO",
            path: "Bassam S Faraj Jr CEO"
        ),
        .executableTarget(
            name: "BassamStudio",
            dependencies: ["Bassam_S_Faraj_Jr_CEO", "NetworkBeyondKit"],
            path: "BassamStudio"
        ),
        // The Network Beyond's shared model lives inside the app package so
        // Swift Playgrounds can open it on its own; it is built and tested here too.
        .target(
            name: "NetworkBeyondKit",
            path: "TheNetworkBeyond.swiftpm/Sources/Model"
        ),
        .testTarget(
            name: "NetworkBeyondTests",
            dependencies: ["NetworkBeyondKit"],
            path: "NetworkBeyondTests"
        ),
        .testTarget(
            name: "ExecutiveWorkflowCoreTests",
            dependencies: ["Bassam_S_Faraj_Jr_CEO"],
            path: "Bassam S Faraj Jr CEOTests"
        ),
    ]
)
