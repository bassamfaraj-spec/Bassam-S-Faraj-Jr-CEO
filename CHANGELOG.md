# Changelog

© 2026 Bassam S Faraj Jr. All rights reserved.

## 1.1.0-beta.1 — pre-release (December 7, 2026)

### New: studios
- `StudioRegistry`: the owner can open new studios. Each studio gets its own portfolio, a starter plan of draft tasks for its kind of work, a public-launch approval request, and a hash-chained ledger entry.
- Six studio kinds: Music & Sound, Film & Television, Invention Lab, Brand & Media, Software & Apps, Civic & Community.
- Founding studios: BSFJ Studio (flagship, holding the October 1 carryover), BSFJ Sound Studio, BSFJ Screen Studio, BSFJ Invention Lab, Bassam Going Beyond Media and Ohio Silicon State Studio.
- CLI: `bsfj-studio studios` and `bsfj-studio open-studio <kind> <name>`, saved to `~/.bsfj-studio/studios.json`.
- Each studio's posting, outreach and payments stay blocked until its own launch review is approved.

### Tests
- 32 tests in 8 suites, all passing on Swift 6.0.3.

## 1.0.0 — December 3, 2026

- First working build of ExecutiveWorkflowCore: guardrails, decision ledger, access policy, CEO daily workflow, BSFJ Studio portfolio, term governance, Sentinel readiness and the `bsfj-studio` CLI.

## Known limits of this pre-release
- Built and tested on Linux only; not yet built in Xcode or run on a Mac.
- Command-line only; no SwiftUI app yet.
- Approvals are tied to a name, not a signed-in account.
