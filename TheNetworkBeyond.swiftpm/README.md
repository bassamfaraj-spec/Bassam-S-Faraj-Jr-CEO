# The Network Beyond — app

**The Eotheverse presents The Network Beyond, from The Brand of Bassam.** Launch: Friday, March 26, 2027.

© 2026 Bassam S Faraj Jr. All rights reserved.

This is the prelaunch app for fans:
- **Launch:** a live countdown, your warp level, a daily check-in and a waitlist sign-up that requires consent.
- **Orbits:** vote for which of the six orbits opens first.
- **Quiz:** three questions that match you to your orbit.
- **Share:** a caption sized to each platform, plus share and follow links.

Points run from Impulse up to Warp 9. Everything stays on the phone (UserDefaults).

## Open it

| Tool | How |
|---|---|
| **Swift Playgrounds** (iPad or Mac) | Open `TheNetworkBeyond.swiftpm` and press Run. |
| **Xcode 15+** | Choose File › Open and pick the `TheNetworkBeyond.swiftpm` folder. Under Signing & Capabilities, set your Team, choose an iPhone or the simulator, then press Run. |
| **VS Code** | Open the repository folder and install the recommended Swift extension. Run the tasks *swift: test* and *bsfj-studio: network*, or *Open The Network Beyond in Xcode*. |

## Layout

- `Sources/Model/NetworkBeyond.swift` is the shared model: orbits, countdown, warp points, poll, quiz, waitlist and share captions. It doesn't use SwiftUI, so the root package builds and tests it on Linux as `NetworkBeyondKit` (see `NetworkBeyondTests/`).
- `Sources/App/` contains the SwiftUI screens (iOS 17+).

## Before the App Store

1. Enroll in the Apple Developer Program and set the Team in Xcode.
2. Replace the placeholder app icon.
3. Send a TestFlight beta to fans.
4. Move waitlist storage to a real service with a privacy notice before collecting emails at scale.
