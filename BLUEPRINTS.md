# Blueprints

© 2026 Bassam S Faraj Jr, also known as Bassam Faraj. All rights reserved.

First prepared October 1, 2026; revised December 17, 2026 to match the source now in this repository. Technical blueprint of the `ExecutiveWorkflowCore` Swift package (`Package.swift`). This is a structural reference, not a security certification or proof of production readiness.

## Package blueprint

```mermaid
flowchart TB
    subgraph Package["ExecutiveWorkflowCore (Package.swift, swift-tools-version 6.0)"]
        direction TB
        subgraph Lib["Library target: Bassam_S_Faraj_Jr_CEO\npath: Bassam S Faraj Jr CEO/"]
            M1["Bassam_S_Faraj_Jr_CEO.swift\n(namespace + version)"]
            M2["AIGuardrails.swift\n(PII redaction, Luhn, RateLimiter actor)"]
            M3["DecisionLedger.swift\n(hash-chained history)"]
            M4["SHA256.swift\n(dependency-free hashing)"]
            M5["StudioAccessPolicy.swift\n(roles, permissions, owner gate)"]
            M6["ExecutiveWorkflow.swift\n(daily review, delegation, decisions, saving)"]
            M7["StudioPortfolio.swift\n(projects, task lanes, approval queue)"]
            M8["TermGovernance.swift\n(term ledger, Good/Bad/Ugly gate)"]
            M9["ReadinessCheck.swift\n(Sentinel probes + JSON report)"]
            M10["OperatorAuth.swift\n(signed-in operators)"]
            M11["ContactConsent.swift\n(consented contacts)"]
            M12["SocialPublishing.swift\n(posting gate + adapters)"]
            Docc["Bassam_S_Faraj_Jr_CEO.docc"]
        end
        subgraph Exec["Executable: bsfj-studio\npath: BassamStudio/"]
            E1["briefing · portfolio · terms ·\nreadiness · redact"]
        end
        subgraph Tests["Test target: ExecutiveWorkflowCoreTests\npath: Bassam S Faraj Jr CEOTests/"]
            T1["67 Swift Testing tests in 13 suites"]
        end
    end

    E1 --> Lib
    Tests --> Lib
    M6 --> M3
    M6 --> M5
    M6 --> M2
    M7 --> M3
    M7 --> M5
    M3 --> M4
    M3 --> M2
    M10 --> M3
    M11 --> M7
    M11 --> M3
    M12 --> M10
    M12 --> M7
    M12 --> M3
    M12 --> M2

    platforms["Platforms: macOS 14+, iOS 17+ (also builds on Linux)"]
    Package --- platforms
```

## Module responsibility blueprint

| Module | Responsibility |
|---|---|
| `AIGuardrails.swift` | Masks emails, phone numbers, SSNs and Luhn-valid card numbers; `RateLimiter` actor (token bucket) for shared limits |
| `DecisionLedger.swift` | Append-only ledger; each entry carries the SHA-256 of the previous one, so `verify()` detects any edit to history. Details are redacted before they are stored |
| `SHA256.swift` | FIPS 180-4 SHA-256 with no dependencies, so the ledger works where CryptoKit is unavailable |
| `StudioAccessPolicy.swift` | Owner / executive / assistant / viewer roles. External actions (publishing, outreach, money movement) are refused without an explicit owner approval, even for the owner |
| `ExecutiveWorkflow.swift` | Storyboard 1: top-three briefing (priority, then deadline), empty state with guidance, delegation, submit-for-decision, approve/decline, completion, sanitized notifications, atomic JSON saving that keeps unsaved work when a save fails |
| `StudioPortfolio.swift` | The BSFJ Studio carryover (6 projects, 40 tasks, approvals #8 and #9). External actions for a project unlock only after its approval request is approved by the owner |
| `OperatorAuth.swift` | The first Studio launch blocker (BSFJ-STUDIO-P0-AUDIT.md): operators sign in with a passphrase kept only as a salted PBKDF2-HMAC-SHA256 hash; sessions expire after 8 hours; 5 failed sign-ins lock an operator out for 15 minutes; the first operator must be the owner, and only a signed-in owner adds others. Approvals take a live owner session, and a payout needs an approval that covers payouts plus a sign-in from the last 5 minutes. Every sign-in event is ledgered |
| `SocialPublishing.swift` | The third Studio launch blocker (BSFJ-STUDIO-P0-AUDIT.md): a post is checked against each platform's caption, hashtag and video limits, against personal data, and against claims of government backing, partners, funding or open positions that lack evidence. Only the signed-in owner approves it, and the approval covers that exact post: any change needs a new approval, and an approval lapses a day after it was given or after the post's scheduled time. The post's project must also hold an owner approval for publishing. An approved post goes out once to each account through an adapter, the same words and media never go to one account twice within a day, and a send with an unknown outcome blocks retries until someone checks the platform. Anyone can hold a post; only the owner approves it again. The framework ships only the hand-off adapter, which gives the post to the owner to publish by hand. Captions and evidence stay out of the ledger |
| `ContactConsent.swift` | The second Studio launch blocker (BSFJ-STUDIO-P0-AUDIT.md): every contact carries the consents they gave (purpose, channel, where and when, and the evidence) and waits for an owner or executive review. A message is allowed only to an approved contact with a live consent for that purpose on that channel, and only when the contact's project holds an owner approval for outreach. Anyone in the studio can record a withdrawal and it applies at once. Addresses stay out of the ledger |
| `TermGovernance.swift` | Implements [TERM-GOVERNANCE-LEDGER.md](./TERM-GOVERNANCE-LEDGER.md): ID format, admissibility, gate, HOLD/BLOCKED remediation, correction packages, version locking, revalidation dates, spelling checks, audit trail |
| `ReadinessCheck.swift` | Storyboard 2: storage and memory probes on any platform; System Integrity Protection and firewall probes on macOS. A probe that cannot read its source reports `unavailable`, which never counts as ready |

## Build blueprint (verified path)

```mermaid
flowchart LR
    A["swift build / swift test"] -->|Clean build,\n81 tests pass| B["ExecutiveWorkflowCore"]
    B --> C["bsfj-studio CLI\n(consuming application)"]
    D["Xcode project"] -->|Synchronized folders pick up\nthe same sources| B
```

```bash
swift build
swift test
swift run bsfj-studio briefing
```

Verified on December 3, 2026 with Swift 6.0.3 on Linux, and again on December 17, 2026: the build is clean and all 81 tests pass (67 in `ExecutiveWorkflowCoreTests`, 14 in `NetworkBeyondTests`). The Xcode project uses synchronized folders, so the new source files are part of its framework target automatically; it has not been rebuilt in Xcode yet. The earlier note about four stale package references (Algorithms, Numerics, RealModule, ComplexModule) does not apply to this repository's project file, which references no remote packages.

## Not built yet

These names appeared in earlier drafts but have no source in this repository, because each depends on an outside system or account that has not been connected:

- Codebeamer client, engineering digital twin, simulation engine runner
- iCloud / CloudKit private document store and multi-cloud storage routing
- QuickBooks, E*TRADE and other financial connections

## Next construction phase

1. Build and test the framework in Xcode on macOS, and run `bsfj-studio readiness` on the Mac to read the real SIP and firewall state.
2. Add a SwiftUI app target on top of `ExecutiveWorkspace` for the daily review (Storyboard 1).
3. Done December 9, 2026: signed-in operators, so approvals are tied to a person, not a name string (`OperatorAuth.swift`).
4. Done December 16, 2026: contacts with consent records before any outreach (`ContactConsent.swift`).
5. Done December 17, 2026: the posting gate (`SocialPublishing.swift`). An adapter that reaches a platform belongs in the app that holds that platform's credentials, and each one is reviewed before it is connected.
6. Next: the OH-01 expression-of-interest form with a privacy notice and consent logging, then the production deployment runbook.
7. Route redaction rules through privacy, security and legal review before calling `AIGuardrails` a complete safety system.

See [ARCHITECTURE-DIAGRAM.md](./ARCHITECTURE-DIAGRAM.md), [PRODUCT-FOOTPRINT-MAP.md](./PRODUCT-FOOTPRINT-MAP.md), [STORYBOARDS.md](./STORYBOARDS.md), and [ROADMAP.md](./ROADMAP.md).

<!-- bassam-links:start -->
---

**Bassam S Faraj Jr** · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC  
[LinkedIn](https://www.linkedin.com/in/bassam-s-faraj-jr) · Instagram [@bassamanova](https://www.instagram.com/bassamanova) · [@classybassy](https://www.instagram.com/classybassy) · Facebook [classybassy](https://www.facebook.com/classybassy) · X [@Bassam_AnovA](https://x.com/Bassam_AnovA) · [@classybassy](https://x.com/classybassy) · Threads [@bassamanova](https://www.threads.net/@bassamanova) · [@classybassy](https://www.threads.net/@classybassy)  
Business inquiries: business@phoenixhovan.com · *The Eotheverse presents The Network Beyond, from The Brand of Bassam — March 26, 2027*
<!-- bassam-links:end -->
