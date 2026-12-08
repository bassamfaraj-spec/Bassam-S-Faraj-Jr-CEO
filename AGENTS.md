# AGENTS.md: the shared brain for every engine

One file, so Codex, VS Code, Xcode's assistant, ChatGPT and Claude all start from the same
facts and the same rules. Codex and VS Code read it directly. Claude Code reads it through
`CLAUDE.md`. The morning run pastes it into ChatGPT (`docs/MORNING-RUN.md`).
Keep it short and true. When something changes, change it here first.

## Who and what

- Owner: **Bassam S Faraj Jr**. Apple Developer Program team **M86Q5S763K**.
- Brand line: *The Eotheverse presents The Network Beyond, from The Brand of Bassam.*
- Launch: **Friday, March 26, 2027, 12:00 AM Eastern.** The plan is in `NEXT-PHASE.md`.
- Products:
  - **The Network Beyond**: iPhone and iPad fan app. Code in `TheNetworkBeyond.swiftpm/Sources` (shared with Swift Playgrounds), Xcode project, tests and TestFlight text in `TheNetworkBeyond-Xcode/`.
  - **Executive workflow core**: the framework in `Bassam S Faraj Jr CEO.xcodeproj`.
  - **BSFJ Studio OS**: Flask web app in the private BSFJ-Studio repository (agents, approvals, contacts, publishing handoff, devices, weather).
  - Marketing drafts: `marketing/` (nothing in it has been posted or paid for).

## The owner's rules (these always win)

1. Treat OH-01 as an independent proposal unless and until legal/public-sector review says otherwise.
2. Do not imply government endorsement, confirmed partners, funded jobs, or open vacancies without evidence.
3. Keep brokerage/IPO/follow-on capital and personal accounts separate from initiative operations.
4. Keep all social/external publishing actions behind explicit owner approval.
5. Do not perform external outreach, posting, recruiting, or payments from draft tasks.

In practice, **drafts are free; sending is the owner's**. No engine posts, emails, spends,
pays, submits to the App Store, makes a repository private or public, or invites testers on
its own. It writes the draft, says what needs approving, and stops.

## What may run unattended ("self-drive")

Allowed: tests, builds, project checks, reports, reviews that only read, drafts written to files.
Never: posting, messaging, advertising spend, payments, App Store or TestFlight submissions,
force-pushes, deleting data, changing account or billing settings.

## Commands

| Do this | Run |
|---|---|
| Model tests (any machine with Swift 6) | `cd TheNetworkBeyond-Xcode/LinuxChecks && swift test` |
| Project check (no Xcode needed) | `python3 TheNetworkBeyond-Xcode/check_project.py` |
| Ad and listing copy lengths | `python3 scripts/check_copy_lengths.py marketing TheNetworkBeyond-Xcode/TestFlight` |
| App tests on a Mac | `scripts/mac/tnb-test.sh quick` (or `lab`, `sanitizers`, `performance`, `all`) |
| The scheduled morning run | `scripts/mac/morning-run.sh engines` and `chatgpt` |
| Studio tests (private repo) | `python -m pytest -o addopts=""` (528 tests) |

## Definition of done

- The change has a test, or says why not. Tests were run, not assumed.
- `check_project.py` passes. If the app gains networking, tracking, encryption or analytics, update the privacy manifest, App Store privacy answers and `TheNetworkBeyond-Xcode/TestFlight/PRIVACY-POLICY.md` first. The app tells fans it collects nothing.
- Plain words in every doc and every message the owner reads on a phone. Say what ran and what did not.
- Public repository: no secrets, keys, tokens, private email addresses, account IDs or financial details.

## Branches

Work on `agents/<topic>`. Never force-push. Open a pull request only when the owner asks.

## How each engine gets this brain

| Engine | What it reads | What it does here |
|---|---|---|
| Claude Code | `CLAUDE.md`, which imports this file | Builds, edits, runs the Linux checks, drafts |
| Codex | this file, plus `scripts/mac/prompts/codex-review.md` | Read-only morning review (`codex exec`) |
| VS Code | this file, `.vscode/tasks.json` | Tasks for tests and checks; the Swift extension |
| Xcode and Xcode Cloud | the project and `TheNetworkBeyond-Xcode/ci_scripts` | Builds, tests, TestFlight uploads |
| ChatGPT | pasted by `morning-run.sh chatgpt` | Turns the plan into today's ordered list |

## Not defined anywhere yet

Autodesk work, the "Faraj Elite system" and the "Creative Companion" are named by the owner but no
file, app or account for them has been shared with any engine. Do not invent them. Ask the owner what they are and where the files live.
