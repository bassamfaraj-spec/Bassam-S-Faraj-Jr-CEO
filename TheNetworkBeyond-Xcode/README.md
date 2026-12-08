# The Network Beyond: Xcode project

An iPhone and iPad app for fans of The Eotheverse. Launch: Friday, March 26, 2027.
Team **M86Q5S763K**, bundle ID `com.phoenixhovan.thenetworkbeyond`, version 0.9 (prelaunch), iOS 17 and later.

This folder holds what Xcode and Xcode Cloud need. The app's own code is shared with
Swift Playgrounds and lives in `../TheNetworkBeyond.swiftpm/Sources`, so there is one copy.

```
TheNetworkBeyond.swiftpm/Sources/     the app (SwiftUI) and the model, shared with Swift Playgrounds
TheNetworkBeyond-Xcode/
  TheNetworkBeyond.xcodeproj/         app, unit-test and UI-test targets; two shared schemes
  App/Info.plist, PrivacyInfo.xcprivacy
  UnitTests/  UITests/                Swift Testing and XCTest
  Quick|Lab|Sanitizers|Screenshots|Performance.xctestplan
  ci_scripts/ci_post_clone.sh         Xcode Cloud: runs check_project.py
  check_project.py                    checks the project without Xcode
  TestFlight/                         beta text, App Store listing, review notes, privacy policy, checklist
  LAB.md                              how it is tested, end to end
```

## Open it

1. Open `TheNetworkBeyond.xcodeproj` in Xcode. Signing is automatic with the team already set.
2. Choose an iPhone simulator, press Run. To test: **Product › Test** runs the Quick plan.

The icon is **temporary** (drawn for this build so TestFlight accepts an upload). Replace
`TheNetworkBeyond.swiftpm/Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png`
with the final 1024 x 1024 art, with no transparency.

## Schemes and test plans

| Scheme | Test plans | Build |
|---|---|---|
| **TheNetworkBeyond** | Quick (default), Lab, Sanitizers, Screenshots | Debug |
| **TheNetworkBeyond-Performance** | Performance | Release |

Details, thresholds and the Instruments checklist: [`LAB.md`](LAB.md).

## Xcode Cloud workflows to create (in Xcode: Integrate › Create Workflow…)

The repository must be private first, and the 207 MB of `*.app` bundles should be removed from the
branch it builds (`../APPLE-DEVELOPER-SERVICES.md`). Workflows are made in Xcode on the Mac; nothing can create them from here.

| Workflow | Start | Scheme and plan | Destinations | Minutes a run |
|---|---|---|---|---|
| App: pull request | Pull request to the main branch | TheNetworkBeyond, **Quick** | 1 iPhone simulator | 4 to 6 |
| App: main | Push to the main branch | TheNetworkBeyond, **Lab** | 4 simulators (see `LAB.md`) | 15 to 25 |
| App: weekly | Schedule, Mondays | TheNetworkBeyond, **Sanitizers**, then TheNetworkBeyond-Performance, **Performance** | 1 iPhone and 1 iPad, plus iOS 17 | 20 to 30 |
| App: TestFlight | Tag matching `beta-*` | Archive, then TestFlight (internal testing) | n/a | 10 to 15 |
| Framework: checks | Pull request / push | "Bassam S Faraj Jr CEO" project, scheme "Bassam S Faraj Jr CEO" | iOS and macOS | 8 to 12 |

Rough month: 30 pull requests x 5 + 30 pushes x 20 + 4 weeklies x 25 + 8 betas x 12 + 30 framework runs x 10
= about 1,150 minutes, or 19 of the 25 included hours. The minutes are estimates: check **Usage** in the Xcode Cloud
section of App Store Connect after a week. If it runs over, make Lab run on two destinations instead of four, or run
Sanitizers every second week. Xcode Cloud sets the build number itself.

## Versions

- `MARKETING_VERSION` (0.9) and `displayVersion` in `Package.swift` must match; `check_project.py` checks it.
- Swift Playgrounds uploads need a higher `bundleVersion` each time. Xcode Cloud numbers its own builds.
- Builds expire 90 days after upload: upload a fresh one in February so a build is live on March 26.
