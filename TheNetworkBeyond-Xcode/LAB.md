# The lab: how The Network Beyond is tested, end to end

Plain version: every change runs through the same ladder, from a one-minute check to a
real iPhone with Instruments. A rung only counts when it has actually run, so this page
says what ran where.

## What has run, and what has not

| Rung | Ran | Where |
|---|---|---|
| 37 model tests (countdown, points, waitlist, quiz, captions, links, saved-data compatibility) | **Yes, all pass** | Swift 6.4.3 on Linux, Swift 6 language mode: `cd TheNetworkBeyond-Xcode/LinuxChecks && swift test` |
| Project check: 72 checks of IDs, files, schemes, plans, versions, icon, privacy claims | **Yes, all pass** | `python3 TheNetworkBeyond-Xcode/check_project.py` |
| Ad and listing copy lengths | **Yes** | `scripts/check_copy_lengths.py` |
| Swift syntax of the UI tests | **Yes** (parses) | Linux |
| Fan-store tests, UI flows, accessibility audits, performance, sanitizers, screenshots | **No, they need Xcode** | Written, not yet run. Expect to adjust a selector or two on the first run |
| Instruments on a real iPhone | **No, needs the phone** | Section 4 below |

## 1. The test plans

Pick the scheme **TheNetworkBeyond** (or **TheNetworkBeyond-Performance**) in Xcode, then the plan.
On a Mac, `scripts/mac/tnb-test.sh <name>` runs a plan from Terminal or VS Code.

| Plan | What runs | Time | Use it |
|---|---|---|---|
| **Quick** (default) | Unit tests: model and fan store, in random order, with coverage | about 1 minute | Every pull request |
| **Lab** | Unit tests, then every UI flow and accessibility audit. Runs twice: normal text, then the largest accessibility text size | 6 to 10 minutes | Every push to the main branch |
| **Sanitizers** | Address Sanitizer with stack-use-after-return and Undefined Behavior Sanitizer, then Thread Sanitizer, over the unit and UI flows | 8 to 12 minutes | Weekly, and before a release |
| **Screenshots** | Walks the five screens and saves numbered pictures into the test report | 2 minutes | Before App Store submission, per device size |
| **Performance** (scheme *-Performance*, Release build) | Launch time, memory, CPU, scrolling smoothness, countdown cost, voting burst | 4 minutes | Weekly, and before a release |

Why two schemes: performance has to be measured in a Release build, the way the App Store
build is made. Debug is several times slower and says nothing. The unit tests need Debug
(`@testable`), so they live in the other scheme.

## 2. What each rung catches

- **Model tests** catch wrong points, off-by-one countdown edges (launch minus one second, plus 86,399 and 86,400), email rules, quiz ties (all 216 answer combinations), captions that overflow a network's limit, and **saved data an update can no longer read**. That last one matters: a tester's progress is stored as JSON, and adding a field the wrong way would silently wipe every tester's progress.
- **Fan-store tests** catch lost saves, wrong messages, and a failed action that still changes the score.
- **UI flows** tap through what a fan does: check in twice, join the waitlist without consent, with a bad email and with a good one, vote, take the quiz, relaunch and rotate.
- **Accessibility audits** (Apple's `performAccessibilityAudit`) check labels, tap-target sizes, clipped text, Dynamic Type and more, on every tab, at the default and the largest text size. Contrast is reported as a note, not a failure, because the app draws text over a gradient and that is a design decision.
- **Sanitizers** catch memory errors, undefined behavior and data races that normal runs miss.
- **Performance** measures launch (cold and until responsive), memory, CPU and scrolling.
  The numbers only compare with earlier runs on the same device. In Xcode, open the report
  and choose **Set Baseline** after the first good run so a later regression turns red.

## 3. Two guards that run without Xcode

- `check_project.py` runs after Xcode Cloud clones the repository (`ci_scripts/ci_post_clone.sh`). It fails the build if the project file is broken, if a version number is one App Store Connect rejects, if the icon has transparency, or if **code that sends data appears** (network, tracking, encryption, location, analytics). The app tells Apple and its fans that it collects nothing, so the build refuses to continue until the privacy manifest, the App Store answers and the privacy policy are updated.
- The model tests also run without Xcode, on Linux or on any Mac with a Swift 6 toolchain:

```bash
cd TheNetworkBeyond-Xcode/LinuxChecks && swift test
```

## 4. Instruments on a real iPhone (by hand)

Xcode Cloud has no phones. Run these on the oldest supported iPhone you own and on the newest,
from a **Release** build (Product › Profile). Record what you see in `~/BassamSystem/evidence/`.

| Instrument (template) | Do this | Good looks like |
|---|---|---|
| **App Launch** | Cold launch 5 times | First frame under 400 ms on a recent iPhone; no long gap before the screen is usable |
| **Time Profiler** | Sit on the Launch tab for a minute, then use every tab | Almost nothing on the main thread while idle. The countdown redraws once a second and should show as a tiny blip |
| **SwiftUI** | Watch view-body updates on the Launch tab | Only the countdown card updates each second. If the whole screen redraws every second, move the clock into its own view |
| **Allocations and Leaks** | Mark a generation, open every tab 10 times, mark again | Persistent memory stays flat; no leaks |
| **Hangs and Animation Hitches** | Scroll the Launch screen and the quiz; rotate on an iPad | No hang of 250 ms or more. Hitch time under 5 ms per second (over 10 is critical) |
| **Network** | Use every feature | **No connections at all.** This proves the privacy claim. Also check Settings › Privacy & Security › App Privacy Report after a day of use: the app should show no network activity |
| **Power Profiler (Energy)** | Leave the app open on the Launch screen for 5 minutes | Negligible; only screen-on time |
| **File Activity** | Check in, vote, reset | Small writes to the app's own preferences only |

After TestFlight users install the app, **Xcode › Window › Organizer** shows launch time, hangs,
crashes, memory and battery for real devices at no cost and with no code in the app. That is the
post-release lab. Target: 99.5% crash-free sessions in the first 100 sessions.

## 5. Devices for Xcode Cloud workflows

| Workflow | Destinations |
|---|---|
| Pull request | One current iPhone simulator |
| Main branch | iPhone SE-size (smallest), a standard iPhone, a Pro Max-size iPhone, and an iPad, newest iOS |
| Weekly | The Main-branch set plus the oldest iOS the app supports (17.0), and the Xcode beta when there is one |

## 6. Ship gate

A build goes to external TestFlight testers, and later to the App Store, only when:

1. Quick, Lab (both text sizes), Sanitizers and Performance are green on the same commit.
2. `python3 TheNetworkBeyond-Xcode/check_project.py` passes, and `python3 scripts/check_copy_lengths.py --release TheNetworkBeyond-Xcode/TestFlight` shows no placeholders.
3. Instruments rows above have been looked at on a real iPhone and nothing is worse than "good looks like".
4. The privacy answers, privacy manifest, `PRIVACY-POLICY.md` and the app all say the same thing.

## 7. First run on the Mac (what to expect)

1. Open `TheNetworkBeyond-Xcode/TheNetworkBeyond.xcodeproj`. The team (M86Q5S763K) is set. If the **Sources** folder shows red, it is the `../TheNetworkBeyond.swiftpm/Sources` path: choose it again from that folder.
2. Run **Quick**. If a unit test fails, that is a real finding.
3. Run **Lab**. The UI tests find things by their on-screen names, written without Xcode in reach. If one fails with "element not found", record the screen in Xcode, and fix the name in `UITests/`. The likely candidates are the waitlist toggle and the Share header.
4. Run **Performance** and set baselines.
5. Create the Xcode Cloud workflows from the table in `README.md`.
