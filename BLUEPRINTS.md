# Blueprints

© 2026 Bassam S Faraj Jr, also known as Bassam Faraj. All rights reserved.

First prepared October 1, 2026; revised December 8, 2026 to match the package source on branch `claude/magical-mendel-oimj85`, which this branch does not contain. The December 3 revision had the test counts, the `NetworkBeyondKit` target and two modules out of date. Technical blueprint of the `ExecutiveWorkflowCore` Swift package (`Package.swift`), which also builds the `NetworkBeyondKit` model of The Network Beyond and its tests. This is a structural reference, not a security certification or proof of production readiness.

## Package blueprint

```mermaid
%%{init: {"flowchart": {"nodeSpacing": 20, "rankSpacing": 28, "wrappingWidth": 300}}}%%
flowchart TB
    subgraph Package["ExecutiveWorkflowCore package · Package.swift · Swift 6.0"]
        direction TB
        subgraph Tests["Tests: ExecutiveWorkflowCoreTests"]
            T1["37 Swift Testing tests\nin 10 suites"]
        end
        subgraph Exec["Executable: bsfj-studio"]
            E1["briefing · portfolio · terms\nreadiness · redact"]
        end
        subgraph KitTests["Tests: NetworkBeyondTests"]
            T2["14 Swift Testing tests\nin 2 suites"]
        end
        subgraph Lib["Library: Bassam_S_Faraj_Jr_CEO"]
            direction TB
            M1["Bassam_S_Faraj_Jr_CEO.swift"]
            M2["AIGuardrails.swift"]
            M3["DecisionLedger.swift"]
            M4["SHA256.swift"]
            M5["StudioAccessPolicy.swift"]
            M6["ExecutiveWorkflow.swift"]
            M7["StudioPortfolio.swift"]
            M8["TermGovernance.swift"]
            M9["ReadinessCheck.swift"]
            M10["DeviceHub.swift"]
            M11["WorkRegister.swift"]
            M12["Bassam_S_Faraj_Jr_CEO.docc"]
            M1 ~~~ M2
            M2 ~~~ M3
            M3 ~~~ M4
            M4 ~~~ M5
            M5 ~~~ M6
            M7 ~~~ M8
            M8 ~~~ M9
            M9 ~~~ M10
            M10 ~~~ M11
            M11 ~~~ M12
        end
        subgraph Kit["Library: NetworkBeyondKit"]
            K1["NetworkBeyond.swift\ncountdown, warp points, quiz,\nwaitlist, FAQ, share captions"]
        end
    end

    T1 --> Lib
    E1 --> Lib
    E1 --> Kit
    T2 --> Kit
```

Module dependencies: `ExecutiveWorkflow` uses `DecisionLedger`, `StudioAccessPolicy` and `AIGuardrails`. `StudioPortfolio` uses `DecisionLedger` and `StudioAccessPolicy`. `DecisionLedger` uses `SHA256` and `AIGuardrails`.

Targets and folders: `Bassam S Faraj Jr CEO/` (library), `BassamStudio/` (executable), `TheNetworkBeyond.swiftpm/Sources/Model` (NetworkBeyondKit), `Bassam S Faraj Jr CEOTests/` and `NetworkBeyondTests/` (tests). Platforms: macOS 14 and later, iOS 17 and later. The package also builds and tests on Linux.

## Module responsibility blueprint

| Module | Responsibility |
|---|---|
| `AIGuardrails.swift` | Masks emails, phone numbers, SSNs and Luhn-valid card numbers; `RateLimiter` actor (token bucket) for shared limits |
| `DecisionLedger.swift` | Append-only ledger; each entry carries the SHA-256 of the previous one, so `verify()` detects any edit to history. Details are redacted before they are stored |
| `SHA256.swift` | FIPS 180-4 SHA-256 with no dependencies, so the ledger works where CryptoKit is unavailable |
| `StudioAccessPolicy.swift` | Owner / executive / assistant / viewer roles. External actions (publishing, outreach, money movement) are refused without an explicit owner approval, even for the owner |
| `ExecutiveWorkflow.swift` | Storyboard 1: top-three briefing (priority, then deadline), empty state with guidance, delegation, submit-for-decision, approve/decline, completion, sanitized notifications, atomic JSON saving that keeps unsaved work when a save fails |
| `StudioPortfolio.swift` | The BSFJ Studio carryover (6 projects, 40 tasks, approvals #8 and #9). External actions for a project unlock only after its approval request is approved by the owner |
| `TermGovernance.swift` | Implements the rules in `TERM-GOVERNANCE-LEDGER.md` (on the claude branch): ID format, admissibility, gate, HOLD/BLOCKED remediation, correction packages, version locking, revalidation dates, spelling checks, audit trail |
| `ReadinessCheck.swift` | Storyboard 2: storage and memory probes on any platform; System Integrity Protection and firewall probes on macOS. A probe that cannot read its source reports `unavailable`, which never counts as ready |
| `DeviceHub.swift` | The owner's devices, Apple signing identity and scheduled runs, as the Bassam System knows them. A device counts as "connected" only with a fresh report from it |
| `WorkRegister.swift` | The Faraj Release Desk work register: the shape of a record, the checks a register must pass, and progress since the review. Records load at run time from `work_register.json` and stay out of source control, because the repository is public |
| `NetworkBeyondKit` (`NetworkBeyond.swift`) | The Network Beyond's shared model: countdown, warp points, orbit quiz, waitlist rules, FAQ and share captions |

## Build blueprint (verified path)

```mermaid
flowchart LR
    A["swift build / swift test\nClean build, 51 tests pass"] --> B["ExecutiveWorkflowCore"]
    B --> C["bsfj-studio CLI\n(consuming application)"]
    D["Xcode project\nSynchronized folders\nuse the same sources"] --> B
```

Run these at the root of branch `claude/magical-mendel-oimj85`. This branch has no root `Package.swift`.

```bash
swift build
swift test
swift run bsfj-studio briefing
```

Verified on December 3, 2026 with Swift 6.0.3 on Linux: the build was clean and 28 tests passed. Re-checked on December 8, 2026 with Swift 6.4.3 on Linux, on a copy of branch `claude/magical-mendel-oimj85` extracted in the cloud container: the build is clean and all 51 tests pass (37 in ExecutiveWorkflowCoreTests, 14 in NetworkBeyondTests). The `bsfj-studio briefing` and `portfolio` commands run, and the portfolio prints six projects with 40 open tasks. The framework's Xcode project (`Bassam S Faraj Jr CEO.xcodeproj`) references no remote packages. On the claude branch it uses synchronized folders, so new source files join its framework target automatically. It has not been built in Xcode yet. The earlier note about four stale package references (Algorithms, Numerics, RealModule, ComplexModule) does not apply to this project file.

## Not built yet

These names appeared in earlier drafts but have no source in the package, because each depends on an outside system or account that has not been connected:

- Codebeamer client, engineering digital twin, simulation engine runner
- iCloud / CloudKit private document store and multi-cloud storage routing
- QuickBooks, E*TRADE and other financial connections

## Next construction phase

1. Build and test the framework in Xcode on macOS, and run `bsfj-studio readiness` on the Mac to read the real SIP and firewall state.
2. Add a SwiftUI app target on top of `ExecutiveWorkspace` for the daily review (Storyboard 1).
3. Add an authenticated operator model so approvals are tied to a signed-in person, not a name string.
4. Add contacts with consent records before any outreach feature.
5. Route redaction rules through privacy, security and legal review before calling `AIGuardrails` a complete safety system.

See `ARCHITECTURE-DIAGRAM.md`, `PRODUCT-FOOTPRINT-MAP.md`, `STORYBOARDS.md`, `ROADMAP.md` and `TERM-GOVERNANCE-LEDGER.md`. Those files and the package itself (`Package.swift`, its sources and tests) are on branch `claude/magical-mendel-oimj85`, not on this one.

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
