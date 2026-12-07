//
//  main.swift
//  bsfj-studio — command-line front end for ExecutiveWorkflowCore
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Bassam_S_Faraj_Jr_CEO

let usage = """
bsfj-studio \(ExecutiveWorkflowCore.version) — \(ExecutiveWorkflowCore.copyright)

Usage:
  bsfj-studio briefing          Morning review: the three most important actions
  bsfj-studio portfolio         BSFJ Studio projects, open tasks and approval queue
  bsfj-studio terms             Term governance ledger and audit trail
  bsfj-studio readiness [--json] Sentinel readiness check of this machine
  bsfj-studio redact <text>     Show what the guardrails remove from a message
  bsfj-studio studios           List every studio and its open work
  bsfj-studio open-studio <kind> <name>
                                Open a new studio (kinds: \(StudioKind.allCases.map(\.rawValue).joined(separator: ", ")))

Studios are saved to ~/.bsfj-studio/studios.json (override with BSFJ_STUDIO_HOME).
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
        ("BRAND-01-#8", "Decide External Social Action Review", 1, "Read the final brand profile and post targets", .high),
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
    let portfolio = StudioPortfolio.carryover
    print("BSFJ Studio portfolio\n")
    for project in portfolio.projects {
        let open = portfolio.tasks(for: project.code, state: .pending).count
        let code = project.code.padding(toLength: 9, withPad: " ", startingAt: 0)
        print("\(code) \(project.title) — \(project.status), \(project.priority) priority, lane \(project.lane), \(open) open tasks")
    }
    print("\nApproval queue")
    for request in portfolio.pendingApprovals {
        print("  #\(request.id) \(request.projectCode): \(request.title) — \(request.state.rawValue)")
    }
    let gate = portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", by: owner)
    if case .denied(let reason) = gate { print("\nExternal posting for BRAND-01: blocked — \(reason)") }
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

func registryStore() -> FileWorkspaceStore {
    let home = ProcessInfo.processInfo.environment["BSFJ_STUDIO_HOME"]
        .map { URL(fileURLWithPath: $0) }
        ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".bsfj-studio")
    return FileWorkspaceStore(url: home.appendingPathComponent("studios.json"))
}

func loadRegistry() throws -> StudioRegistry {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    if let data = try registryStore().read() { return try decoder.decode(StudioRegistry.self, from: data) }
    return StudioRegistry.founding(owner: owner, at: Date())
}

func saveRegistry(_ registry: StudioRegistry) throws {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    try registryStore().write(encoder.encode(registry))
}

func printStudio(_ studio: Studio) {
    let open = studio.portfolio.tasks.filter { $0.state != .done }.count
    let code = studio.code + String(repeating: " ", count: max(1, 13 - studio.code.count))
    print("\(code) \(studio.name) — \(studio.kind.displayName), lead \(studio.lead)")
    print("             \(studio.mission)")
    print("             \(studio.portfolio.projects.count) projects · \(open) open tasks · "
          + "\(studio.portfolio.pendingApprovals.count) approvals waiting\n")
}

func printStudios() throws {
    let registry = try loadRegistry()
    try saveRegistry(registry)
    print("Studios of \(ExecutiveWorkflowCore.owner)\n")
    registry.studios.forEach(printStudio)
}

func openStudio(_ args: [String]) throws {
    guard let kindText = args.first, let kind = StudioKind(rawValue: kindText.lowercased()), args.count > 1 else {
        print("Usage: bsfj-studio open-studio <kind> <name>")
        print("Kinds: \(StudioKind.allCases.map(\.rawValue).joined(separator: ", "))")
        exit(2)
    }
    var registry = try loadRegistry()
    let studio = try registry.open(name: args.dropFirst().joined(separator: " "), kind: kind, by: owner)
    try saveRegistry(registry)
    print("Opened a new studio.\n")
    printStudio(studio)
    print("Starter plan:")
    for task in studio.portfolio.tasks { print("  [\(task.id)] \(task.title)") }
    print("\nPosting, outreach and payments stay blocked until you approve its public launch review.")
}

let arguments = Array(CommandLine.arguments.dropFirst())
do {
    switch arguments.first {
    case "briefing": try printBriefing()
    case "portfolio": printPortfolio()
    case "terms": printTerms()
    case "readiness": try printReadiness(json: arguments.contains("--json"))
    case "redact":
        let result = AIGuardrails.redact(arguments.dropFirst().joined(separator: " "))
        print(result.text)
    case "studios": try printStudios()
    case "open-studio": try openStudio(Array(arguments.dropFirst()))
    default: print(usage)
    }
} catch {
    FileHandle.standardError.write(Data("Error: \(error)\n".utf8))
    exit(1)
}
