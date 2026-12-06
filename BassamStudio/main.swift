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
  bsfj-studio redact <text>     Show what the guardrails remove from a message
  bsfj-studio network           The Network Beyond: countdown, orbits and the agents' handoff queue
"""

let owner = StudioMember(name: ExecutiveWorkflowCore.owner, role: .owner)

func day(_ offset: Int, from now: Date = Date()) -> Date {
    now.addingTimeInterval(TimeInterval(offset) * 86_400)
}

func dateText(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    return formatter.string(from: date)
}

func printBriefing() throws {
    var workspace = ExecutiveWorkspace(members: [owner, StudioMember(name: "Studio Assistant", role: .assistant)])
    let starters: [(String, String, Int, String, ActionPriority)] = [
        ("APP-01-P0.1", "Close the Studio launch-blocker checklist", 2, "Implement the authenticated operator model", .critical),
        ("BRAND-01-B0", "Launch Bassam Going Beyond coming-soon posts", 1, "Approve the drafted posts in the Picsart preview", .high),
        ("OH-01-#9", "Decide Initiative Public Launch Review", 3, "Get the legal/public-sector review back", .high),
        ("MUS-01-1", "Finalize Echo Frequency vocal recording", 7, "Book the vocal session", .medium),
        ("INV-01-4", "NovaLatch prior-art search", 10, "Write the search plan", .medium),
    ]
    for (id, title, due, next, priority) in starters {
        try workspace.add(ActionItem(id: id, title: title, owner: owner.name, deadline: day(due),
                                     nextStep: next, priority: priority), by: owner.name)
    }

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

func printReadiness(json: Bool) throws {
    let report = SentinelReadiness.run(SentinelReadiness.standardProbes)
    if json {
        print(String(decoding: try report.json(), as: UTF8.self))
        return
    }
    print("Sentinel readiness — \(report.host)\n")
    for result in report.results {
        let mark = switch result.status { case .pass: "PASS"; case .fail: "FAIL"; case .unavailable: "N/A " }
        print("[\(mark)] \(result.check): \(result.detail)")
    }
    print("\nOverall: \(report.isReady ? "READY" : "NOT READY")")
}

/// Work the BSFJ Studio agents carry for The Network Beyond. "Agent" here is a
/// role in the studio, not an autonomous process: each item names who does it
/// and whether it needs the owner.
let networkHandoff: [(agent: String, task: String, state: String)] = [
    ("Studio Engineer", "App package builds; shared model passes its tests on Linux", "done"),
    ("Studio Engineer", "Open TheNetworkBeyond.swiftpm in Xcode, set your Team, run on iPhone", "needs owner (Apple ID)"),
    ("Studio Designer", "Coming-soon image, flame mark, ember palette", "done"),
    ("Social Agent", "Going Beyond announcement, Instagram + X, Dec 6 4:00 PM ET", "scheduled"),
    ("Social Agent", "Interactive prelaunch page: countdown, orbit quiz, poll, share captions", "done (private link)"),
    ("Social Agent", "Connect @classybassy, Facebook and LinkedIn for the next posts", "needs owner (sign-in)"),
    ("Studio Assistant", "Morning pickup with Bassam", "6:30 AM ET, Dec 7"),
    ("Studio Engineer", "TestFlight beta for fans before 3.26.27", "after Apple Developer enrollment"),
]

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

let arguments = Array(CommandLine.arguments.dropFirst())
do {
    switch arguments.first {
    case "briefing": try printBriefing()
    case "portfolio": printPortfolio()
    case "terms": printTerms()
    case "network": printNetwork()
    case "readiness": try printReadiness(json: arguments.contains("--json"))
    case "redact":
        let result = AIGuardrails.redact(arguments.dropFirst().joined(separator: " "))
        print(result.text)
    default: print(usage)
    }
} catch {
    FileHandle.standardError.write(Data("Error: \(error)\n".utf8))
    exit(1)
}
