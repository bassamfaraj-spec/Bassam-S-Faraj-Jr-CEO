# Bassam S Faraj Jr CEO — ExecutiveWorkflowCore

© 2026 Bassam S Faraj Jr, also known as Bassam Faraj. All rights reserved.

An original Swift framework and command-line app that turn the studio's planning documents into working software: the CEO daily review, delegation and decisions with a tamper-evident ledger, the BSFJ Studio portfolio and approval gates, term governance, and Sentinel device readiness checks.

## Run it

```bash
swift build
swift test
swift run bsfj-studio briefing
swift run bsfj-studio portfolio
swift run bsfj-studio terms
swift run bsfj-studio readiness --json
swift run bsfj-studio redact "Email pat@example.com"
swift run bsfj-studio studios
```

Requires Swift 6.0 or later (Xcode 16+ on macOS, or a Swift toolchain on Linux).

## What maps to what

| Planning document | Implemented in |
|---|---|
| [STORYBOARDS.md](./STORYBOARDS.md) — Storyboard 1, CEO daily workflow | `ExecutiveWorkflow.swift`, `DecisionLedger.swift`, `AIGuardrails.swift` |
| [STORYBOARDS.md](./STORYBOARDS.md) — Storyboard 2, Sentinel readiness | `ReadinessCheck.swift` |
| [BSFJ-STUDIO-CARRYOVER.md](./BSFJ-STUDIO-CARRYOVER.md) — projects, tasks, approvals, guardrails | `StudioPortfolio.swift`, `StudioAccessPolicy.swift` |
| [TERM-GOVERNANCE-LEDGER.md](./TERM-GOVERNANCE-LEDGER.md) | `TermGovernance.swift` |
| [BLUEPRINTS.md](./BLUEPRINTS.md) | `Package.swift` and all of the above |
| New studios (Dec 7, 2026) | `StudioRegistry.swift` — `swift run bsfj-studio studios`, `swift run bsfj-studio open-studio film "My Studio"` |

Storyboard 3 (Flawless Life concierge booking) is not implemented: it needs a real provider roster and booking terms first.

See [PORTFOLIO-INDEX.md](./PORTFOLIO-INDEX.md) for every planning document.
