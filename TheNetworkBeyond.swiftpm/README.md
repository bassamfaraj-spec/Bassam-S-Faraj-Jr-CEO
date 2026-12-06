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
| **Xcode 15+** | Choose File › Open and pick the `TheNetworkBeyond.swiftpm` folder. The team (M86Q5S763K, Apple Development: Bassam Faraj) is already set. Choose your iPhone, iPad or *My Mac (Designed for iPad)*, then press Run. Signing needs the Mac whose Keychain holds the certificate's private key. |
| **VS Code** | Open the repository folder and install the recommended Swift extension. Run the tasks *swift: test* and *bsfj-studio: network*, or *Open The Network Beyond in Xcode*. |

## Layout

- `Sources/Model/NetworkBeyond.swift` is the shared model: orbits, countdown, warp points, poll, quiz, waitlist and share captions. It doesn't use SwiftUI, so the root package builds and tests it on Linux as `NetworkBeyondKit` (see `NetworkBeyondTests/`).
- `Sources/App/` contains the SwiftUI screens (iOS 17+).

## Before the App Store

1. Check that team M86Q5S763K is in the paid Apple Developer Program, which TestFlight and the App Store need. Free teams can still run the app on your own devices.
2. Replace the placeholder app icon.
3. Send a TestFlight beta to fans.
4. Move waitlist storage to a real service with a privacy notice before collecting emails at scale.

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
