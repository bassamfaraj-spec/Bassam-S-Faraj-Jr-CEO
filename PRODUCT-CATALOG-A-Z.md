# Product catalog A–Z

© 2026 Bassam S Faraj Jr, also known as Bassam Faraj. All rights reserved.

Prepared December 17, 2026. An alphabetical catalog of the owner's products and product candidates, built only from the owner's own records: the planning documents in this repository, the Founder & CExO Xcode project (`BassamSFarajJrCascade.swift` and `_Faraj_Operating_System/04_Finance_Hub/Product_Lineup_2026-08-23.md`), BSFJ Studio OS, and the PhoneixHovaN portfolio. It is a working reference. It does not certify that any product is built, legally cleared, or ready to sell, and nothing here is listed for sale. Prices are the owner's own draft ranges or left blank for the owner to set.

## How to read the A–Z column

Each product shows the next gate it must pass in the Keelport **A–Z Completion Runbook** (the runbook `KeelportCascadeGenerator` writes into every cascade export):

| Gate | Meaning |
|---|---|
| A – Access | Owner access to every account, portal and source file the product needs |
| B – Build | A clean build and working exports |
| C – Credentials | Secrets kept in a vault, rotated, and only referenced in code or documents |
| D – Decisions | A named approver for medical, legal, privacy, payment, store and partner decisions |
| E – Export | Only approved packets leave, and only to the intended channel |
| Z – Zero blockers | No open release-blocking item |

A product is offered to customers only after it passes Z, which matches step 5 of the Master Work Register's execution order ("Qualify each release against acceptance criteria before marking it complete or offering it to customers").

## Product map

```mermaid
flowchart LR
    Owner["Bassam S Faraj Jr"]

    subgraph Core["Bassam System core"]
        EWC["ExecutiveWorkflowCore<br/>BassamEngine · BassamSystem · AIGuardrails"]
        Studio["BSFJ Studio OS"]
        Phoenix["Phoenix Hovan app<br/>Founder & CExO Xcode project"]
    end

    subgraph Keelport["Keelport"]
        KMCP["Keelport MCP Server"]
        ARI["AR Infusion<br/>Starter · Medical Review · Enterprise Cascade"]
        KLine["Medical Study Board · Family Health Relay<br/>Media Commerce Studio · Adult Wellness Safety Desk"]
        KCat["Sentinel · ChatGPT ProFi<br/>Flawless Life · Finance Hub & Money Center"]
    end

    subgraph PSC["Phone Security Cascade"]
        PSCP["BassamDM · Carrier Lock Auditor · eSIM Kit<br/>Emergency Calling Pack · Evidence Packet Builder<br/>Telecom Security Training · Cellular Justice OS"]
    end

    subgraph Creative["Creative and media"]
        StudioProj["Echo Frequency · Metasphere<br/>NovaLatch · Bassam Going Beyond"]
        PH["PhoneixHovaN, MIT licensed<br/>Neon Echo · Copper Comet · Glass Horizon<br/>Silent Static · Wild Marathon"]
    end

    subgraph Candidates["Candidates on HOLD in the term ledger"]
        AB["Amber Bloom<br/>Mac storage offload"]
        Brands["Faraj Elite Systems · Creative Companion · Faraj CRM"]
    end

    subgraph Channels["Commerce and cloud"]
        QB["QuickBooks: connected"]
        Stripe["Stripe: authorize"]
        Shopify["Shopify: sign in"]
        ASC["App Store Connect"]
        Cloud["iCloud · Toshiba drive · other clouds"]
    end

    Owner --> EWC
    Owner --> KMCP
    Owner --> PSCP
    Owner --> StudioProj
    Owner --> AB
    EWC --> Studio
    EWC --> Phoenix
    KMCP --> ARI
    KMCP --> KLine
    KMCP --> KCat
    Studio --> QB
    Studio --> Stripe
    Phoenix --> ASC
    ARI --> ASC
    PSCP --> Shopify
    PH --> Shopify
    AB --> Cloud
    Owner --> Brands
    StudioProj --> PH
```

## Catalog

"Proposed tier" is a starting proposal for the owner, not a decision. Every price is set by the owner.

| Product | Family | What it does | Evidence | Next A–Z gate | Platforms | Proposed tier |
|---|---|---|---|---|---|---|
| Adult Wellness and Harm Reduction Safety Desk | Keelport lineup | Age-gated, consent-aware review paths for adult-wellness and harm-reduction topics | Specified in `BassamSFarajJrCascade.swift` | D – legal, age-gating and safety review | Keelport service | Paid, enterprise |
| Amber Bloom *(candidate name, HOLD)* | New | Reviews Mac "System Data" and offloads large files to an external drive and cloud storage | Requested December 17, 2026; plan in [CLOUD-MIGRATION-RUNBOOK.md](./CLOUD-MIGRATION-RUNBOOK.md) | A – the Mac connection is failing | macOS first | Free scan, paid automation |
| AR Infusion (FEAT-004) | Keelport catalog | AR product demos | Catalog entry only | B – no source or target hardware defined | To be defined | — |
| AR Infusion Enterprise Cascade | Keelport membership | Release ladder, MCP routing packet, automation checklist, hardware approval gates, A–Z readiness packet | Specified in cascade code | C – App Store Connect key, product ID and price | iOS and macOS via App Store | Paid, monthly |
| AR Infusion Medical Review | Keelport membership | Study-ready packets that keep product ideas separate from clinical claims | Specified in cascade code | D – licensed medical and legal review | iOS and macOS | Paid, monthly |
| AR Infusion Medical Study Board | Keelport lineup | Turns AR use-case ideas into non-diagnostic study packets for qualified reviewers | Specified in cascade code | D – licensed medical review | Keelport service | Paid, enterprise |
| AR Infusion Starter | Keelport membership | Launch documents, assistant actions, safety gates and help guides | Specified in cascade code | C – App Store Connect key, product ID and price | iOS and macOS | Paid, monthly; free trial is the owner's call |
| Bassam Going Beyond (BRAND-01) | Brand | Brand positioning, profile and launch copy | Drafts in BSFJ Studio; approval #8 pending | D – owner approval #8, external social action review | Social channels | Free brand content |
| Bassam System core (ExecutiveWorkflowCore) | Core platform | Swift package: orchestration, iCloud document store, multi-cloud storage, collaboration ledger, access policy, AIGuardrails | [BLUEPRINTS.md](./BLUEPRINTS.md) reports a clean build and passing tests; the source is not in this repository and was not re-verified here | A – source lives on the Mac | macOS 14+, iOS 17+ | Internal platform |
| BassamDM Personal Security Dashboard (PSC-002) | Phone Security Cascade | Local dashboard over device, account and incident registers; never stores passwords | Draft spec | B – SwiftUI MVP not built | macOS and iOS | Paid app, price to be set |
| BSFJ Studio OS (APP-01) | Core platform | Command center for projects, agents, approvals and demo finance with a two-step payout gate | Launched December 17, 2026: 7 of 8 audit checkpoints pass; the 8th needs the Mac's data | C – Stripe test key and Plaid sandbox keys, then the P0 audit blockers | Any OS with Python 3; browser or phone on the same network | Owner's call: self-hosted or hosted |
| Carrier Account Lock Auditor (PSC-003) | Phone Security Cascade | Checklist, carrier call script, ticket register and fraud evidence packet | New draft | B – kit not assembled | Any OS (documents) | Paid, inside the Personal Phone Security Check offer |
| Cellular Justice OS | Phone Security Cascade | Public call-to-action for telecom security and accountability protocols | Generated December 17, 2026 by `KeelportCascadeGenerator.writeTelecomCascade` | D – legal review under the evidence-required rule | Any OS (document) | Free |
| ChatGPT ProFi (FEAT-003) | Keelport catalog | Executive communications and media review | Product brief only | A – no runnable source located | To be defined | — |
| Copper Comet | PhoneixHovaN | About 9-minute short-film screenplay | Published under MIT | Z – released | Any | Free (MIT) |
| Creative Companion *(owner-named, HOLD)* | Brand | Not described in any repository | No source found | A – owner to supply source and description | — | — |
| Echo Frequency (MUS-01) | Studio music | Original song in production | Lyrics draft; recording, mix/master and metadata pending | B – finish recording, mix and master | Streaming and download through a distributor | Paid |
| Emergency Calling Resilience Pack (PSC-005) | Phone Security Cascade | Backup emergency-calling plan, wallet card, location-first script, trusted-contact checklist | New draft; phase 1 in the owner's release order | B – pack not assembled | Any OS, print | Free (highest safety value) |
| eSIM Transition Training Kit (PSC-004) | Phone Security Cascade | Training deck, glossary, device notes, carrier setup worksheet | New draft | B – kit not assembled | Any OS | Free (the owner's plan calls it public education) |
| Evidence Packet Builder (PSC-006) | Phone Security Cascade | Timeline, evidence index, complaint tracker, export bundle | New draft | B – templates not built | Any OS | Paid, inside the Evidence Packet Setup offer |
| Family Health and Wellness Relay | Keelport lineup | Routes reviewed education, wellness and care-navigation content | Specified in cascade code | D – content review | Keelport service | Paid, enterprise |
| Faraj CRM *(owner-named, HOLD)* | Business systems | Not found in any repository | No source found | A – owner to supply source and description | — | — |
| Faraj Elite Systems *(owner-named, HOLD)* | Brand | Not found in any repository | No source found | A – owner to supply source and description | — | — |
| Finance Hub & Money Center | Keelport catalog | Financial services hub | Catalog says "live"; no deployment located | A – locate the deployment | To be defined | Regulated: legal review before any offer |
| Flawless Life (FEAT-005, Teleport) | Keelport catalog | VIP concierge, events and digital delivery | Requested; no providers located | D – providers, privacy and cancellation terms | To be defined | Paid service |
| Glass Horizon | PhoneixHovaN | Generative art script that renders seeded SVG artworks | Rendered December 17, 2026 (seed 42) | Z – released | Any OS with Python 3 | Free (MIT) |
| Keelport MCP Server | Keelport lineup | Coordination backbone for release packets, channel routing and audit trails | Specified in cascade code; no server code found | B – no implementation | Server, any cloud | Paid, enterprise |
| Media Commerce Studio | Keelport lineup | Routes music, film and brand content through rights, claims and safety review | Specified in cascade code | B – no implementation | Keelport service | Paid |
| Metasphere (TV-01) | Studio TV | TV series in development | 8-episode outline; pilot, series bible and budget pending | B – pilot script | Pitch and licensing | Licensing |
| Neon Echo | PhoneixHovaN | Synthwave/alt-pop song with lyrics, chords and production notes | Published under MIT | Z – released | Any | Free (MIT) |
| NovaLatch (INV-01) | Studio invention | Invention concept; details withheld here | Concept stage; prior-art search and disclosure pending | D – prior-art search and counsel before any public disclosure | — | Licensing |
| Phoenix Hovan app (Founder & CExO Xcode project) | Core platform | Assistant with document, invoice and restore tools; billing; branded documents; team export; storefront check; hi-res media pipeline; Keelport generators | Linux check December 17, 2026: 11 of 14 Foundation-only files compile after one fix; see "Run log" | B – fix the branding type, restore `Gameplan`, then build in Xcode | iOS and macOS | Paid app (StoreKit present) |
| Rogue Anthem *(candidate title, HOLD)* | Studio music | Proposed title for an untitled music session | Silent Static pick, music seed 3 | D – owner picks the title | — | — |
| Sentinel Device Operations (FEAT-001) | Keelport catalog | Device readiness checks: SIP, firewall, storage, telemetry | Source files are iCloud placeholders | A – download the real source from iCloud (runbook step 6) | macOS | To be defined |
| Silent Static | PhoneixHovaN | Randomized codename and creative-brief CLI, used to name the candidates above | 7 of 7 tests pass (December 17, 2026) | Z – released | Any OS with Python 3 | Free (MIT) |
| Telecom Security Training (PSC-007) | Phone Security Cascade | Training modules on authentication, CPNI, SIM fraud and escalation | New draft | D – legal review of the curriculum | Any OS | Paid license, price to be set |
| Wild Marathon | PhoneixHovaN | Invented team sport with a full rulebook | Published under MIT | Z – released | Any | Free (MIT) |

### Sellable offers (owner's draft pricing)

From "Minimum Sellable Offers" in the owner's Product Lineup (August 23, 2026). Ranges are the owner's placeholders, not final prices.

| Offer | Draft price (USD) | Built from |
|---|---:|---|
| Personal Phone Security Check | 0 to 99 | Carrier Account Lock Auditor, device checklist, Emergency Calling Resilience Pack |
| Evidence Packet Setup | 99 to 499 | Evidence Packet Builder, support-call script |
| Small Business Mobile Account Hardening | 499 to 2,500 | Telecom Security Training, carrier lock policy, MFA plan, incident playbook |
| Telecom Security Training License | To be set | Telecom Security Training |
| BassamDM App | To be set | BassamDM Personal Security Dashboard |

### Internal, archived and excluded

- **Internal, not for sale:** Founder Recovery Launch Kit (PSC-008), the Faraj Legal eSign handoff packet, and the Ohio Silicon State Initiative (OH-01). OH-01 stays an independent proposal under the carryover guardrails and is never presented as a product.
- **Archived, on hold:** 250TB Harddrive with Graphic Movement, and Anti Terror/Hack/Cyber (RAWAR). Reviving either needs a reactivation request and a defined scope ([ROADMAP.md](./ROADMAP.md)). The 250TB Harddrive project overlaps Amber Bloom, so the owner can revive it in place of starting a new name.
- **Tracked privately:** nine app and project folders that BSFJ Studio's curation registry found on the Mac. Their source repository is private, so they are listed only in the owner's private catalog.
- **Excluded, not owner products:** the seven third-party `.app` bundles stored at the root of this repository, plus forks of other people's open-source projects and starter repositories in the same GitHub account.

## Launch order

1. **Free first, already released:** promote the five PhoneixHovaN works: Neon Echo, Copper Comet, Glass Horizon, Silent Static and Wild Marathon. They are MIT licensed and passed gate Z.
2. **Safety first, as the owner's release order says:** Emergency Calling Resilience Pack, then Carrier Account Lock Auditor, then Evidence Packet Builder.
3. **Memberships:** AR Infusion Starter after App Store Connect product IDs and prices exist (gate C).
4. **Platform:** BSFJ Studio OS after the P0 audit blockers close (authenticated approvals, contact consent, deployment runbook).
5. **Everything in gate D:** only after the named reviewer signs off.

Public posting, outreach and payments stay behind explicit owner approval, as the carryover guardrails require.

## Commerce readiness (December 17, 2026)

| Channel | Status | Next step |
|---|---|---|
| QuickBooks | Connected. The eight free items were added on December 18, 2026, at $0, on the company's default income account | Add the 17 paid items from [commerce/products.csv](./commerce/products.csv) once prices are set |
| Stripe | Connector needs authorization. BSFJ Studio already has a test-key path with live-payment safety locks | Authorize the connector; start with a `sk_test_` key as Studio's `.env.example` says |
| Shopify | Connector needs signing in again | Sign in, then create draft products |
| App Store Connect | Membership prices are configured outside source control, per the Keelport rule | Create the API key in a vault; set product IDs and prices |
| Plaid | Studio integration, locked to sandbox, no keys set | Add sandbox keys locally, never in chat |
| PayPal | Connector listed in this session; not checked | Owner decides whether it is a channel |
| Salesforce | No connector in this session | Connect one, or choose another CRM |
| Faraj CRM | Not found | Owner to supply |

## Run log, December 17, 2026

| What ran | Result |
|---|---|
| BSFJ Studio OS, launched locally with no live keys | 7 of 8 checkpoints from [BSFJ-STUDIO-P0-AUDIT.md](./BSFJ-STUDIO-P0-AUDIT.md) pass. Checkpoint 8 (carryover projects) needs the Mac's `data/studio.db`. No real money or bank was touched |
| Keelport generators, built with Swift 6.0.3 on Linux | Produced the AR Infusion Cascade, the Faraj Legal eSign Handoff and the Cellular Justice OS Cascade. They are not committed here: the A–Z "E – Export" gate allows only approved packets out |
| Phoenix Hovan Swift sources on Linux | 11 of 14 Foundation-only files compile once `DocumentBranding.BrandStyle` changes from an `enum` with stored properties to a `struct` (that error fails on every platform). `AgentOrchestrator` and `ExecutionPacketBuilder` need a `Gameplan` type that is not in the repository. `ChatGPTClient` depends on the Apple-only `AssistantService` |
| Silent Static | 7 of 7 tests pass; named Amber Bloom (tech seed 2) and Rogue Anthem (music seed 3) |
| Glass Horizon | Rendered a seed-42 artwork |
| Lucid | Imported the product map above into a Lucidchart document in the owner's account |
| Mac connection | Refused five times with no cause given; Mac-only items stay at gate A |

See [TERM-GOVERNANCE-LEDGER.md](./TERM-GOVERNANCE-LEDGER.md) for the new candidate names, [CLOUD-MIGRATION-RUNBOOK.md](./CLOUD-MIGRATION-RUNBOOK.md) for the Mac storage and cloud plan, and [PORTFOLIO-INDEX.md](./PORTFOLIO-INDEX.md) for the full document set.
