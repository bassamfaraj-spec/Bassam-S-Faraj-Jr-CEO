//
//  main.swift
//  bsfj-studio — command-line front end for ExecutiveWorkflowCore
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Bassam_S_Faraj_Jr_CEO
import NetworkBeyondKit

let usage = """
bsfj-studio \(ExecutiveWorkflowCore.version) — \(ExecutiveWorkflowCore.copyright)

Usage:
  bsfj-studio briefing          Morning review: the three most important actions
  bsfj-studio portfolio         BSFJ Studio projects, open tasks and approval queue
  bsfj-studio terms             Term governance ledger and audit trail
  bsfj-studio readiness [--json] Sentinel readiness check of this machine
  bsfj-studio preflight [--json] Deployment preflight: this machine's checks plus an audit of this
                                checkout for private data, secrets, key files, stray email
                                addresses and app bundles (exits 1 when a check fails)
  bsfj-studio redact <text>     Show what the guardrails remove from a message
  bsfj-studio network           The Network Beyond: countdown, orbits and the agents' handoff queue
  bsfj-studio register [words] [--priority N]
                                Faraj Release Desk work register (from work_register.json)
  bsfj-studio snapshot          Every panel as one JSON document, for the control-panel dashboard
  bsfj-studio links             Bassam S Faraj Jr's public links, the fan questions and their answers
  bsfj-studio post-check [--to instagram,threads,x] [--video SECONDS | --image] [caption]
                                Check a caption against each platform's limits and the studio's rules
                                on claims and personal data (reads the caption from standard input if
                                none is given). Checking posts nothing.
"""

let owner = StudioMember(name: ExecutiveWorkflowCore.owner, role: .owner)

/// The end of a calendar day in Eastern time: a task due that day stays due
/// all day and is overdue the next morning. Due dates are fixed; they don't
/// move with the day the briefing runs.
func due(_ isoDay: String) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    let parts = isoDay.split(separator: "-").compactMap { Int($0) }
    let start = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))!
    return calendar.date(byAdding: DateComponents(day: 1, second: -1), to: start)!
}

func dateText(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    formatter.timeZone = TimeZone(identifier: "America/New_York")  // the owner's day
    return formatter.string(from: date)
}

func todaysWorkspace() throws -> ExecutiveWorkspace {
    var workspace = ExecutiveWorkspace(members: [owner, StudioMember(name: "Studio Assistant", role: .assistant)])
    // Due dates pinned on 2026-12-09 to the dates the 2026-12-08 briefing showed.
    let starters: [(String, String, String, String, ActionPriority)] = [
        ("FAR-019", "Prove the Time Machine backup on the Toshiba drive", "2026-12-09", "Run scripts/mac/backup-check.sh on the MacBook Air", .critical),
        ("APP-01-P0.1", "Close the Studio launch-blocker checklist", "2026-12-10", "All five launch blockers built (runbook Dec 17); next, run bsfj-studio preflight on the MacBook Air and tick DEPLOYMENT-RUNBOOK.md section 5", .critical),
        ("BRAND-01-B0", "Next Going Beyond posts", "2026-12-10", "Connect @classybassy, Facebook and LinkedIn; Windsor's free plan has no room for more accounts, so upgrade it or post from the apps", .high),
        ("OH-01-O0.1", "Prepare the Ohio Silicon State Initiative executive brief", "2026-12-15", "Brief done Dec 16; first email to a law firm is in your Gmail drafts (Dec 19): press Send; the cover note follows once a firm signs on", .high),
        ("MUS-01-1", "Finalize Echo Frequency vocal recording", "2026-12-15", "Studio list and booking request ready Dec 19 (private): pick a studio and send it", .medium),
        ("INV-01-4", "NovaLatch prior-art search", "2026-12-18", "Search plan ready Dec 17 (private); send the invention description so the searches can run", .medium),
    ]
    for (id, title, date, next, priority) in starters {
        try workspace.add(ActionItem(id: id, title: title, owner: owner.name, deadline: due(date),
                                     nextStep: next, priority: priority), by: owner.name)
    }
    return workspace
}

func printBriefing() throws {
    let workspace = try todaysWorkspace()
    let briefing = workspace.briefing()
    print("Good morning, \(owner.name). Here is today’s review.\n")
    if case .empty(let message) = briefing.state { print(message); return }
    for (n, item) in briefing.topActions.enumerated() {
        print("\(n + 1). \(item.title)")
        print("   Owner: \(item.owner) · Due: \(dateText(item.deadline)) · Priority: \(item.priority)")
        print("   Next step: \(item.nextStep)\n")
    }
    print("Overdue: \(briefing.overdueCount) · Awaiting your decision: \(briefing.awaitingDecision.count)")
    print("Ledger: \(workspace.ledger.entries.count) entries, chain \(workspace.ledger.verify() == .intact ? "intact" : "BROKEN")")
}

func printPortfolio() {
    let portfolio = StudioPortfolio.current
    print("BSFJ Studio portfolio\n")
    for project in portfolio.projects {
        let open = portfolio.tasks(for: project.code, state: .pending).count
        let code = project.code.padding(toLength: 9, withPad: " ", startingAt: 0)
        print("\(code) \(project.title) — \(project.status), \(project.priority) priority, lane \(project.lane), \(open) open tasks")
    }
    print("\nApproval queue")
    for request in portfolio.approvals {
        let by = request.decidedBy.map { " by \($0)" } ?? ""
        print("  #\(request.id) \(request.projectCode): \(request.title) — \(request.state.rawValue)\(by)")
    }
    let gate = portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", by: owner)
    switch gate {
    case .denied(let reason): print("\nExternal posting for BRAND-01: blocked — \(reason)")
    default: print("\nExternal posting for BRAND-01: allowed for the owner (approval #8 granted)")
    }
}

func printTerms() {
    let ledger = TermLedger.current
    for record in ledger.records.values.sorted(by: { $0.entry.id < $1.entry.id }) {
        print("\(record.entry.id) “\(record.entry.spelling)” — \(record.status.rawValue), gate \(record.gate.rawValue)")
        for failure in record.failures { print("  ✗ \(failure)") }
        print("  Audit trail:")
        for audit in record.audit { print("   · \(audit.touchpoint): \(audit.result)\(audit.notes.isEmpty ? "" : " — \(audit.notes)")") }
    }
}

func mark(_ status: ReadinessStatus) -> String {
    switch status { case .pass: "PASS"; case .fail: "FAIL"; case .unavailable: "N/A " }
}

func printReadiness(json: Bool) throws {
    let report = SentinelReadiness.run(SentinelReadiness.standardProbes)
    if json {
        print(String(decoding: try report.json(), as: UTF8.self))
        return
    }
    print("Sentinel readiness — \(report.host)\n")
    for result in report.results { print("[\(mark(result.status))] \(result.check): \(result.detail)") }
    print("\nOverall: \(report.isReady ? "READY" : "NOT READY")")
}

/// Addresses on the studio's own domain are published on purpose (the business
/// address, the owner's signature); any other address in git is a finding.
let publishedDomains = [String(Eotheverse.businessEmail.split(separator: "@").last ?? "")]

/// Launch blocker 5: the automated half of DEPLOYMENT-RUNBOOK.md's hardening
/// checklist, run from anywhere inside the checkout.
func printPreflight(json: Bool) throws {
    let here = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
    let report = SentinelReadiness.preflight(in: here, publishedDomains: publishedDomains)
    let failed = report.results.filter { $0.status == .fail }.count
    if json {
        print(String(decoding: try report.json(), as: UTF8.self))
    } else {
        print("Deployment preflight — \(report.host)\n")
        for result in report.results { print("[\(mark(result.status))] \(result.check): \(result.detail)") }
        print("\nOverall: \(report.isReady ? "READY" : "NOT READY")\(failed > 0 ? " — \(failed) to fix" : "")")
        print("The checks only you can make are in DEPLOYMENT-RUNBOOK.md, section 5.")
    }
    if failed > 0 { exit(1) }
}

/// Work the BSFJ Studio agents carry for The Network Beyond. "Agent" here is a
/// role in the studio, not an autonomous process: each item names who does it
/// and whether it needs the owner.
let networkHandoff: [(agent: String, task: String, state: String)] = [
    ("Studio Engineer", "App package builds; shared model passes its tests on Linux", "done"),
    ("Studio Engineer", "Open TheNetworkBeyond.swiftpm on the MacBook Air, run it on iPhone and iPad", "needs owner (your Mac)"),
    ("Studio Designer", "Coming-soon image, flame mark, ember palette", "done"),
    ("Social Agent", "Going Beyond announcement, Instagram + X, Dec 6 4:00 PM ET", "scheduled"),
    ("Social Agent", "Interactive prelaunch page: countdown, orbit quiz, poll, share captions", "done (public link)"),
    ("Studio Writer", "Answers: the Eotheverse, The Network Beyond, the six orbits and ten fan questions (page and app)", "done"),
    ("Studio Writer", "Bassam S Faraj Jr links on every document, the prelaunch page, the app and bsfj-studio links", "done"),
    ("Studio Designer", "What's coming next: six Stories and an 18-second Reel", "done"),
    ("Social Agent", "What's coming next Reel: live on Instagram Dec 16, 6:07 AM ET (Threads and X preview opened for noon Dec 16, not confirmed)", "done (Instagram)"),
    ("Studio Writer", "Facebook and Instagram monologue: 60-second script, 30-second cut, captions", "needs owner (record it)"),
    ("Studio Designer", "ClassyBassy launch kit, feed image and three Stories", "done"),
    ("Social Agent", "Connect @classybassy, Facebook and LinkedIn for the next posts", "needs owner (sign-in; Windsor free plan is full)"),
    ("Studio Designer", "Stories and Reels from your own photos", "needs owner (send photos)"),
    ("Studio Assistant", "Bassam morning run: tests, briefing, panels refresh, post check", "daily 6:13 AM ET"),
    ("Studio Engineer", "Signing: team M86Q5S763K set in the app package", "done"),
    ("Studio Engineer", "Contacts and consent model: launch blocker 2 of 5", "done"),
    ("Studio Engineer", "Posting gate: every post waits for your signed-in approval of that exact post (launch blocker 3 of 5)", "done"),
    ("Studio Writer", "OH-01 legal, public-sector and political-separation review packet for an Ohio attorney (O0.2)", "needs owner (choose from the shortlist)"),
    ("Studio Engineer", "OH-01 interest form: privacy notice, consent logging, review, withdrawal and deletion (launch blocker 4 of 5)", "done (closed until counsel reviews the notice)"),
    ("Studio Writer", "OH-01 interest form wording and privacy notice, draft for counsel (O1.4)", "needs owner (send it to the attorney)"),
    ("Studio Writer", "OH-01 attorney shortlist: five Columbus firms, the bar referral line and what to ask (private)", "done (Dec 18)"),
    ("Studio Writer", "OH-01 first email to a law firm: conflict check and fixed-fee quote, addressed to the shortlist's first firm (private)", "needs owner (press Send in your Gmail drafts)"),
    ("Studio Engineer", "Deployment runbook, hardening checklist and preflight check (launch blocker 5 of 5)", "done (checklist items need owner)"),
    ("Studio Engineer", "Preflight accepts the seven app bundles you chose to keep (Dec 15, PR #7) and flags any new one", "done"),
    ("Studio Writer", "NovaLatch prior-art search plan (INV-01), kept private", "needs owner (send the description)"),
    ("Studio Writer", "Echo Frequency vocal session: five Columbus studios and a booking request (private)", "needs owner (pick a studio and send it)"),
    ("Social Agent", "Metasphere spotlight, Instagram + Threads + X, Dec 23 12:00 PM ET: key art, four slides, captions, logline A", "scheduled"),
    ("Social Agent", "NovaLatch spotlight, slide 2 under wraps (FAR-029): live on Instagram Dec 19, 4:51 PM ET, instead of Dec 30", "needs owner (check Threads, X and any Dec 30 copy)"),
    ("Studio Designer", "BSFJ Studio OS spotlight for Jan 6: shot list, title card, phone frame, vote card, a Reel script and captions for Instagram, Threads, X and LinkedIn", "needs owner (send the recording through the private upload page)"),
    ("Studio Designer", "60 days to launch, Jan 25: feed image, three Stories and captions for Instagram, Threads, X and LinkedIn", "needs owner (Instagram post kept up since Dec 23; Threads, X, Stories and LinkedIn on Jan 25)"),
    ("Studio Designer", "ClassyBassy picks #1 for Jan 13: cover, closing and three pick slides, caption for Instagram and Facebook", "needs owner (send three photos and the picks)"),
    ("Studio Designer", "Launch week: Tomorrow image and two Stories for Mar 25; launch-day image, 12-second Reel, three Stories and captions for Mar 26", "needs owner (winning orbit from the vote count, Mar 19)"),
    ("Studio Engineer", "Orbit vote counter at vote.phoenixhovan.com: one vote per browser, closes 9 AM ET Mar 19; the Count my vote link is ready for the prelaunch page and in the app", "needs owner (test a vote from your phone; the page link goes up once it counts)"),
    ("Studio Engineer", "phoenixhovan.com home page: countdown, the six orbits, follow links, FAQ and a share image, live at phoenixhovan.com with www redirecting to it (Jan 2)", "done (send a test email to the business address and open the page on your phone)"),
    ("Studio Agents", "All six flagship products started together, one task each (Dec 16)", "in progress"),
    ("Studio Engineer", "TestFlight beta for fans before 3.26.27", "needs App Store Connect (paid Apple Developer Program)"),
]

func printLinks() {
    print("\(Eotheverse.owner) · Chief Executive Officer · Faraj Management Inc (Faraj MGMT) · PhoenixHovaN LLC")
    print(Eotheverse.credit + " — March 26, 2027\n")
    for h in Eotheverse.handles {
        print("  \(h.platform.rawValue.padding(toLength: 10, withPad: " ", startingAt: 0)) \(h.display.padding(toLength: 20, withPad: " ", startingAt: 0)) \(h.url.absoluteString)")
    }
    print("  Business   \(Eotheverse.businessEmail)\n")
    print("Questions, answered")
    for item in FAQ.all {
        print("  \(item.question)\n    \(item.answer)")
    }
}

func printNetwork() {
    let countdown = Countdown(now: Date())
    print(Eotheverse.credit)
    print("\(countdown.headline) — launch Friday, March 26, 2027\n")
    print("Orbits")
    for orbit in Orbit.all {
        print("  \(orbit.name.padding(toLength: 15, withPad: " ", startingAt: 0)) \(orbit.projectCode.padding(toLength: 9, withPad: " ", startingAt: 0)) \(orbit.status) — \(orbit.tagline)")
    }
    print("\nBSFJ Studio agents — handoff queue")
    for item in networkHandoff {
        print("  [\(item.state)] \(item.agent): \(item.task)")
    }
}

func printRegister(_ args: [String]) throws {
    let register = try WorkRegister.loadDefault()
    var words: [String] = []
    var priority: Int?
    var i = 0
    while i < args.count {
        if args[i] == "--priority", i + 1 < args.count, let p = Int(args[i + 1]) { priority = p; i += 2; continue }
        words.append(args[i]); i += 1
    }
    let shown = register.search(words.joined(separator: " ")).filter { priority == nil || $0.recommendedPriority == priority }
    print("\(register.source) work register — reviewed \(register.reviewed)")
    print("\(register.records.count) records (\(register.maintained.count) maintained + \(register.related.count) related) · "
          + "\(register.externalActionCount) external actions · showing \(shown.count)\n")
    for p in 1...4 {
        let group = shown.filter { $0.recommendedPriority == p }
        guard !group.isEmpty else { continue }
        print("P\(p) — \(WorkRecord.meaning(ofPriority: p)) (\(group.count))")
        for r in group {
            print("  \(r.id)  \(r.name) — \(r.lastRecordedState.lowercased()) · \(r.phase)")
            print("           Next gate: \(r.nextAcceptanceGate)")
            for note in register.progress(for: r.id) {
                print("           Since review (\(note.date)): \(note.done)")
                print("           Still needs: \(note.stillNeeds)")
            }
        }
        print("")
    }
}

/// Checks a caption the way the posting gate will, before any preview opens.
func printPostCheck(_ args: [String]) {
    var platforms: [SocialPlatform] = [.instagram, .threads, .x]
    var media: [SocialMedia] = []
    var words: [String] = []
    var i = 0
    while i < args.count {
        switch args[i] {
        case "--to" where i + 1 < args.count:
            platforms = args[i + 1].split(separator: ",").compactMap { name in
                SocialPlatform.allCases.first { $0.rawValue.lowercased() == name.lowercased() }
            }
            i += 2
        case "--video" where i + 1 < args.count:
            media = [SocialMedia(kind: .video, reference: "video", seconds: Double(args[i + 1]))]
            i += 2
        case "--image":
            media = [SocialMedia(kind: .image, reference: "image")]
            i += 1
        default:
            words.append(args[i])
            i += 1
        }
    }
    var caption = words.joined(separator: " ")
    if caption.isEmpty {
        caption = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
            .trimmingCharacters(in: .newlines)
    }
    let desk = SocialDesk(publicContacts: [Eotheverse.businessEmail])
    let content = PostContent(caption: caption, media: media, targets: platforms.map { SocialTarget($0, "account") })
    for platform in platforms {
        let rules = PlatformRules.of(platform)
        let tags = rules.maxHashtags.map { " · \(PlatformRules.hashtags(in: caption)) of \($0) hashtags" } ?? ""
        print("\(platform.rawValue.padding(toLength: 10, withPad: " ", startingAt: 0)) "
              + "\(PlatformRules.length(of: caption, on: platform)) of \(rules.maxCaption) characters\(tags)")
    }
    let claims = ClaimCheck.claims(in: caption)
    print("Claims needing evidence: \(claims.isEmpty ? "none" : claims.map(\.rawValue).joined(separator: ", "))")
    let problems = desk.problems(with: content)
    if problems.isEmpty {
        print("Ready to submit for the owner's approval.")
    } else {
        print("Fix before submitting:")
        for problem in problems { print("  - \(problem)") }
    }
}

// MARK: - Snapshot for the control panels

struct Snapshot: Encodable {
    struct Action: Encodable { let id, title, owner, due, priority, nextStep: String }
    struct Approval: Encodable { let id: Int; let project, title, state: String; let decidedBy: String? }
    struct Project: Encodable { let code, title, status, priority, lane: String; let openTasks: Int; let now: String }
    struct Record: Encodable {
        let id, name, state, gate, phase, source, sourceDate: String
        let priority: Int
        let parent: String?
        let progress: [RegisterProgress]
    }
    struct Register: Encodable {
        let source, reviewed: String
        let total, maintained, related, externalActions: Int
        let records: [Record]
    }
    struct OrbitRow: Encodable { let name, project, status, tagline, color: String }
    struct Handoff: Encodable { let agent, task, state: String }
    struct Network: Encodable {
        let credit, launch: String
        let daysToLaunch: Int
        let orbits: [OrbitRow]
        let handoff: [Handoff]
    }
    let generatedAt: String
    let owner: String
    let today: [Action]
    let overdue: Int
    let ledgerIntact: Bool
    let approvals: [Approval]
    let projects: [Project]
    let register: Register?
    let registerProblem: String?
    let network: Network
    let readiness: ReadinessReport
    let devices: [HubDevice]
    let signing: SigningIdentity
    let runs: [ScheduledRun]
}

func printSnapshot() throws {
    let now = Date()
    let iso = ISO8601DateFormatter()
    let dayOnly = ISO8601DateFormatter()
    dayOnly.formatOptions = [.withFullDate]
    dayOnly.timeZone = TimeZone(identifier: "America/New_York")  // dates as the owner's calendar shows them
    let workspace = try todaysWorkspace()
    let briefing = workspace.briefing(at: now)
    let portfolio = StudioPortfolio.current

    var register: Snapshot.Register?
    var problem: String?
    do {
        let r = try WorkRegister.loadDefault()
        register = Snapshot.Register(
            source: r.source, reviewed: r.reviewed, total: r.records.count, maintained: r.maintained.count,
            related: r.related.count, externalActions: r.externalActionCount,
            records: r.records.map {
                Snapshot.Record(id: $0.id, name: $0.name, state: $0.lastRecordedState, gate: $0.nextAcceptanceGate,
                                phase: $0.phase, source: $0.sourceKey, sourceDate: $0.sourceDate,
                                priority: $0.recommendedPriority, parent: $0.parentWorkstream, progress: r.progress(for: $0.id))
            })
    } catch {
        problem = "\(error)"
    }

    let countdown = Countdown(now: now)
    let snapshot = Snapshot(
        generatedAt: iso.string(from: now),
        owner: owner.name,
        today: workspace.dueSoon(at: now).map {
            Snapshot.Action(id: $0.id, title: $0.title, owner: $0.owner, due: dayOnly.string(from: $0.deadline),
                            priority: "\($0.priority)", nextStep: $0.nextStep)
        },
        overdue: briefing.overdueCount,
        ledgerIntact: workspace.ledger.verify() == .intact,
        approvals: portfolio.approvals.map {
            Snapshot.Approval(id: $0.id, project: $0.projectCode, title: $0.title, state: $0.state.rawValue, decidedBy: $0.decidedBy)
        },
        projects: portfolio.projects.map {
            Snapshot.Project(code: $0.code, title: $0.title, status: $0.status, priority: "\($0.priority)", lane: $0.lane,
                             openTasks: portfolio.tasks(for: $0.code).filter { $0.state != .done }.count,
                             now: portfolio.tasks(for: $0.code, state: .inProgress).map(\.title).joined(separator: "; "))
        },
        register: register,
        registerProblem: problem,
        network: Snapshot.Network(
            credit: Eotheverse.credit, launch: iso.string(from: Eotheverse.launch), daysToLaunch: countdown.days,
            orbits: Orbit.all.map { Snapshot.OrbitRow(name: $0.name, project: $0.projectCode, status: $0.status,
                                                      tagline: $0.tagline, color: $0.colorHex) },
            handoff: networkHandoff.map { Snapshot.Handoff(agent: $0.agent, task: $0.task, state: $0.state) }),
        readiness: SentinelReadiness.preflight(in: URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true),
                                               publishedDomains: publishedDomains, at: now),
        devices: DeviceHub.devices,
        signing: DeviceHub.signing,
        runs: DeviceHub.runs)

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    encoder.dateEncodingStrategy = .iso8601
    print(String(decoding: try encoder.encode(snapshot), as: UTF8.self))
}

let arguments = Array(CommandLine.arguments.dropFirst())
do {
    switch arguments.first {
    case "briefing": try printBriefing()
    case "portfolio": printPortfolio()
    case "terms": printTerms()
    case "network": printNetwork()
    case "links": printLinks()
    case "post-check": printPostCheck(Array(arguments.dropFirst()))
    case "register": try printRegister(Array(arguments.dropFirst()))
    case "snapshot": try printSnapshot()
    case "readiness": try printReadiness(json: arguments.contains("--json"))
    case "preflight": try printPreflight(json: arguments.contains("--json"))
    case "redact":
        let result = AIGuardrails.redact(arguments.dropFirst().joined(separator: " "))
        print(result.text)
    default: print(usage)
    }
} catch {
    FileHandle.standardError.write(Data("Error: \(error)\n".utf8))
    exit(1)
}
