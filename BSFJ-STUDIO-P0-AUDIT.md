# BSFJ Studio P0 audit

Captured: 2026-10-01
Source workspace audited: `/Users/bassamfaraj/BSFJ-Studio.worktrees/launch-new-products-banking-integration`

## Scope

This audit covers APP-01 P0 tasks carried from Studio:

- P0.1 Feature and launch-blocker audit
- P0.2 Workflow QA checkpoints
- P0.3 Operating-cost and revenue-path worksheet scaffold

## P0.1 Feature inventory and launch blockers

### Confirmed implemented now

- Project registry with status/priority tracking
- Agent registry (role records)
- Task lists and approval queue
- Demo finance dashboard
- Payout approval gate with explicit safeguards
- Optional Plaid read-only connection flow with safety locks
- Distribution checklist tracking for manual submissions

### External-launch blockers (ordered)

| Priority | Blocker | Why this blocks launch | Evidence |
|---|---|---|---|
| P0 | No execution engine for tasks | Agent rows are static role definitions; no worker runtime or automation dispatch exists. | `app/seed.py`, `app/main.py` |
| P0 | No social publishing/messaging integration | Brand and OH-01 workflows cannot publish or outreach from Studio. | `README.md`, `app/main.py` routes |
| P0 | No consented contact pipeline | There is no approved recipient/contact model for one-to-one outreach. | `app/db.py` schema (no contacts table) |
| P0 | No authenticated multi-user control plane | Approvals rely on local operator context, not role-based auth for delegated operations. | `app/main.py`, `app/templates/approvals.html` |
| P1 | Local-first deployment posture | Current run path is local Flask + SQLite; no production runbook in repo. | `README.md`, `run.sh` |
| P1 | Banking and payouts intentionally gated | Real banking/payout actions are correctly restricted, so "auto launch" cannot occur by design. | `app/banking.py`, `app/payments.py` |
| P1 | No recruiting workflow backend | OH-01 talent interest is draft content only; no intake form pipeline for external applicants. | `data/studio.db` task/content state |
| P2 | No analytics funnel instrumentation | No measurable external campaign telemetry path is defined yet. | `app/main.py`, templates |

## P0.2 QA workflow checkpoints

These checks should pass before any production-connectivity work:

1. Dashboard/agents/approvals/finance/banking/intake pages return HTTP 200.
2. Approval state changes persist and reflect in queue ordering.
3. Payout gate enforces release approval before payout approval.
4. `send-real` path remains blocked unless all safety conditions are met.
5. Banking link token and exchange endpoints fail safely when not configured.
6. Intake scan/suggest/curate keeps unknown files unreviewed (no unsafe auto-linking).
7. Distribution status updates are idempotent per `(project, platform)`.
8. New carryover projects/tasks remain readable in project detail pages.

## P0.3 Operating-cost and revenue-path worksheet scaffold

### Cost buckets to fill

| Bucket | Example line items | Status |
|---|---|---|
| Hosting/runtime | app hosting, backups, domain, TLS | Missing owner inputs |
| Data/security | logging retention, key management, incident tooling | Missing owner inputs |
| Integrations | social APIs, distribution tooling, messaging provider | Missing owner inputs |
| Legal/compliance | counsel review, policy drafting, filing costs | Missing owner inputs |
| Creative production | music, design, video, editing contractors | Missing owner inputs |
| Operations | PM/admin support, QA cadence | Missing owner inputs |

### Revenue-path assumptions to validate

| Track | Preconditions | Current readiness |
|---|---|---|
| Music releases | Final audio, rights metadata, distributor accounts | Draft only |
| Brand collaborations | Approved outreach process, consented contacts, offer templates | Draft only |
| Software tools/services | Defined offer, billing, support process | Not defined |
| Invention licensing | Prior-art evidence, disclosure strategy, counsel review | Early concept |
| TV/story IP deals | Script package, pitch assets, representation strategy | Early development |

## Immediate next execution order

1. Implement authenticated operator model for approvals and payout controls.
2. Add explicit contacts + consent data model and review workflow.
3. Add social/distribution integration adapters behind owner approval gates.
4. Add OH-01 expression-of-interest intake flow with privacy notice and consent logging.
5. Add production deployment runbook and environment hardening checklist.

## Status update (2026-12-08)

All five items above are built in the Studio repository (branch
`agents/bsfj-studio-work-transfer`), together with the task execution engine,
device readiness and the Weather page. 528 automated tests pass.

### Blockers

| Priority | Blocker | Status | Where |
|---|---|---|---|
| P0 | No execution engine for tasks | Resolved: run queue, background worker and per-role draft handlers. A run only writes a draft, sets its task to In Review and asks for approval when needed. | `app/agent_runtime.py`, `app/worker.py`, `app/agent_handlers/` |
| P0 | No social publishing/messaging integration | Resolved as a manual handoff: owner-approved publish requests (content fingerprinted, delivered once) produce the final post, distributor package or email draft for Bassam to send himself. Nothing posts automatically; future API adapters sit behind a kill switch. | `app/publishing.py`, `app/adapters/` |
| P0 | No consented contact pipeline | Resolved: contacts with per-scope consent, owner verification, revocation and Do Not Contact. Publishing checks consent at delivery time. | `app/contacts.py` |
| P0 | No authenticated multi-user control plane | Resolved: owner sign-in, assistant and viewer accounts, roles on every route, CSRF protection, a sign-in throttle and an append-only audit log. | `app/security.py`, `app/operators.py` |
| P1 | Local-first deployment posture | Runbook ready for this Mac, a private Tailscale setup or a hosted HTTPS server, with a hardening checklist, preflight script and backups. Where the Studio runs is still the owner's decision. | `docs/DEPLOYMENT.md`, `docs/HARDENING-CHECKLIST.md`, `scripts/check_env.py` |
| P1 | Banking and payouts intentionally gated | Still gated by design. Payouts now claim the record before calling Stripe and send one idempotency key, so a double click or retry cannot pay twice. | `app/main.py`, `app/payments.py` |
| P1 | No recruiting workflow backend | Resolved for expressions of interest only: OH-01 form with privacy notice, consent log and owner review, off by default. No recruiting, jobs or vacancies. | `app/interest.py` |
| P2 | No analytics funnel instrumentation | Open. | |

### P0.2 checkpoints

All eight checkpoints are automated and pass (`tests/test_qa_checkpoints.py`;
mapping in `docs/QA-CHECKPOINTS.md`). The suite found four defects, all fixed:
concurrent send-real submissions could pay out twice; intake suggestions
matched part of a word; the Plaid "not configured" messages never named the
encryption key; and a task with no agent showed "None".

### Added beyond this audit

- BassamDM device readiness across Real, XR and AI worlds: a Mac check-in
  that also proves the Time Machine backup, and one-time QR test links that
  check WebXR, WebGL2 and QR support in a phone's or headset's browser
  (`app/devices.py`, `docs/BASSAMDM.md`).
- Weather: Apple WeatherKit forecasts for planning outdoor shoots, with a
  10-day Good / Fair / Poor outlook per place. It stays within the 500,000
  calls a month that the Apple Developer Program includes: each forecast is
  cached until WeatherKit's expiry, and calls stop at a monthly budget
  (`app/weather.py`, `docs/WEATHERKIT.md`). TestFlight and Xcode Cloud plans:
  `APPLE-DEVELOPER-SERVICES.md`.
- BRAND-01 and OH-01 seeded with their carryover tasks and review-gated
  approvals.

### Waiting on the owner

1. Choose where the Studio runs and set its owner password.
2. Run the BassamDM check-in on the Mac to prove the Toshiba backup.
3. Fill in the P0.3 cost and revenue inputs.
4. Legal and public-sector review before any OH-01 public launch.
5. Create the WeatherKit key to turn on the Weather page, then follow
   `APPLE-DEVELOPER-SERVICES.md` for TestFlight and Xcode Cloud.
