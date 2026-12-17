//
//  Bassam_S_Faraj_Jr_CEOTests.swift
//  Bassam S Faraj Jr CEOTests
//
//  Created by Bassam Faraj on 9/16/26.
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import Bassam_S_Faraj_Jr_CEO

private let start = Date(timeIntervalSince1970: 1_790_000_000)
private let owner = StudioMember(name: "Bassam S Faraj Jr", role: .owner)
private let exec = StudioMember(name: "Chief of Staff", role: .executive)
private let assistant = StudioMember(name: "Studio Assistant", role: .assistant)
private let viewer = StudioMember(name: "Observer", role: .viewer)

// MARK: - Guardrails

@Suite struct GuardrailTests {
    @Test func luhnAcceptsValidCards() {
        #expect(AIGuardrails.passesLuhn("4111 1111 1111 1111"))
        #expect(AIGuardrails.passesLuhn("5555-5555-5555-4444"))
        #expect(AIGuardrails.passesLuhn("378282246310005"))
    }

    @Test func luhnRejectsInvalidInput() {
        #expect(!AIGuardrails.passesLuhn("4111 1111 1111 1112"))
        #expect(!AIGuardrails.passesLuhn("1234"))
        #expect(!AIGuardrails.passesLuhn("4111a111111111111"))
    }

    @Test func redactsEveryKind() {
        let text = "Email jane.doe@example.com, call (614) 555-0142, SSN 123-45-6789, card 4111 1111 1111 1111."
        let result = AIGuardrails.redact(text)
        #expect(result.text == "Email [EMAIL], call [PHONE], SSN [SSN], card [CARD].")
        #expect(result.counts[.email] == 1)
        #expect(result.counts[.phone] == 1)
        #expect(result.counts[.socialSecurityNumber] == 1)
        #expect(result.counts[.paymentCard] == 1)
        #expect(!result.isClean)
    }

    @Test func leavesNonCardNumbersAlone() {
        let result = AIGuardrails.redact("Order 4111 1111 1111 1112 ships in 3 days.")
        #expect(!result.text.contains("[CARD]"))
        #expect(result.counts[.paymentCard] == 0)
    }

    @Test func cleanTextIsUnchanged() {
        let result = AIGuardrails.redact("Mix and master Echo Frequency by Friday.")
        #expect(result.isClean)
        #expect(result.text == "Mix and master Echo Frequency by Friday.")
    }

    @Test func rateLimiterSpendsAndRefills() async {
        let limiter = RateLimiter(capacity: 2, refillPerSecond: 1)
        #expect(await limiter.allow("notify", at: start))
        #expect(await limiter.allow("notify", at: start))
        #expect(await !limiter.allow("notify", at: start))
        #expect(await limiter.allow("other", at: start))
        #expect(await limiter.allow("notify", at: start.addingTimeInterval(1)))
        #expect(await limiter.remaining("notify", at: start.addingTimeInterval(10)) == 2)
    }
}

// MARK: - Ledger

@Suite struct LedgerTests {
    @Test func sha256MatchesKnownVectors() {
        #expect(SHA256.hex("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        #expect(SHA256.hex("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(SHA256.hex(String(repeating: "a", count: 1000))
                == "41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3")
    }

    @Test func chainVerifiesAndDetectsTampering() throws {
        var ledger = DecisionLedger()
        ledger.record(actor: "A", action: "created", subject: "X", at: start)
        ledger.record(actor: "B", action: "approved", subject: "X", at: start.addingTimeInterval(60))
        #expect(ledger.verify() == .intact)
        #expect(ledger.entries[1].previousHash == ledger.entries[0].hash)

        let encoder = JSONEncoder()
        var json = String(decoding: try encoder.encode(ledger), as: UTF8.self)
        json = json.replacingOccurrences(of: "\"approved\"", with: "\"declined\"")
        let tampered = try JSONDecoder().decode(DecisionLedger.self, from: Data(json.utf8))
        #expect(tampered.verify() == .broken(atEntry: 2))
    }

    @Test func ledgerNeverStoresRawPII() {
        var ledger = DecisionLedger()
        let entry = ledger.record(actor: "A", action: "note", subject: "X", detail: "Reach me at a@example.com", at: start)
        #expect(entry.detail == "Reach me at [EMAIL]")
    }
}

// MARK: - Access policy

@Suite struct AccessPolicyTests {
    @Test func rolesHaveExpectedPermissions() {
        #expect(StudioAccessPolicy.check(assistant, .prepareDraft).isAllowed)
        #expect(!StudioAccessPolicy.check(assistant, .approve).isAllowed)
        #expect(StudioAccessPolicy.check(exec, .decide).isAllowed)
        #expect(!StudioAccessPolicy.check(viewer, .prepareDraft).isAllowed)
    }

    @Test func externalActionsNeedOwnerApproval() {
        #expect(!StudioAccessPolicy.check(owner, .publishExternally).isAllowed)
        #expect(!StudioAccessPolicy.check(owner, .moveMoney).isAllowed)
        #expect(StudioAccessPolicy.check(owner, .publishExternally, ownerApproved: true).isAllowed)
        #expect(!StudioAccessPolicy.check(exec, .moveMoney, ownerApproved: true).isAllowed)
    }
}

// MARK: - Executive workflow

@Suite struct ExecutiveWorkflowTests {
    func workspace() throws -> ExecutiveWorkspace {
        var ws = ExecutiveWorkspace(members: [owner, exec, assistant, viewer])
        let items: [(String, ActionPriority, Int)] = [("A", .medium, 1), ("B", .critical, 5), ("C", .high, 2),
                                                      ("D", .high, 1), ("E", .low, -1)]
        for (id, priority, days) in items {
            try ws.add(ActionItem(id: id, title: "Item \(id)", owner: owner.name,
                                  deadline: start.addingTimeInterval(Double(days) * 86_400),
                                  nextStep: "Do \(id)", priority: priority), by: owner.name, at: start)
        }
        return ws
    }

    @Test func briefingShowsTopThreeByPriorityThenDeadline() throws {
        let briefing = try workspace().briefing(at: start)
        #expect(briefing.state == .ready)
        #expect(briefing.topActions.map(\.id) == ["B", "D", "C"])
        #expect(briefing.overdueCount == 1)
    }

    @Test func dueSoonListsEveryActiveTaskDueWithinTwoDays() throws {
        var ws = try workspace()
        #expect(ws.dueSoon(at: start).map(\.id) == ["D", "C", "A", "E"])
        try ws.complete("D", by: owner.name, at: start)
        #expect(ws.dueSoon(at: start).map(\.id) == ["C", "A", "E"])
        #expect(ws.dueSoon(at: start, within: 6 * 86_400).map(\.id) == ["B", "C", "A", "E"])
    }

    @Test func emptyBriefingExplainsItself() {
        let briefing = ExecutiveWorkspace(members: [owner]).briefing(at: start)
        guard case .empty(let message) = briefing.state else { Issue.record("expected empty state"); return }
        #expect(!message.isEmpty)
        #expect(briefing.topActions.isEmpty)
    }

    @Test func fullDelegationAndDecisionFlowIsRecorded() throws {
        var ws = try workspace()
        try ws.delegate("B", to: assistant.name, by: owner.name,
                        note: "Client contact is pat@example.com", at: start)
        #expect(ws.items.first { $0.id == "B" }?.status == .delegated)
        #expect(ws.notifications.last?.recipient == assistant.name)
        #expect(ws.notifications.last?.message.contains("[EMAIL]") == true)
        #expect(ws.notifications.last?.message.contains("pat@example.com") == false)

        try ws.submitForDecision("B", by: assistant.name, summary: "Draft ready", decider: owner.name, at: start)
        #expect(ws.briefing(at: start).awaitingDecision.map(\.id) == ["B"])

        try ws.decide("B", approve: true, by: owner.name, reason: "Looks right", at: start)
        #expect(ws.items.first { $0.id == "B" }?.status == .done)
        #expect(ws.ledger.history(for: "B").map(\.action) == ["created", "delegated", "submitted", "approved"])
        #expect(ws.ledger.verify() == .intact)
    }

    @Test func assistantsCannotDelegateOrDecide() throws {
        var ws = try workspace()
        #expect(throws: WorkflowError.self) { try ws.delegate("A", to: exec.name, by: assistant.name) }
        try ws.submitForDecision("A", by: assistant.name, summary: "Ready", decider: owner.name, at: start)
        #expect(throws: WorkflowError.self) { try ws.decide("A", approve: true, by: assistant.name) }
        #expect(throws: WorkflowError.self) {
            try ws.submitForDecision("C", by: assistant.name, summary: "x", decider: viewer.name)
        }
    }

    @Test func rejectsUnknownAndDuplicateItems() throws {
        var ws = try workspace()
        #expect(throws: WorkflowError.unknownItem("Z")) { try ws.complete("Z", by: owner.name) }
        #expect(throws: WorkflowError.duplicateItem("A")) {
            try ws.add(ActionItem(id: "A", title: "dup", owner: owner.name, deadline: start, nextStep: "",
                                  priority: .low), by: owner.name)
        }
        #expect(throws: WorkflowError.unknownMember("Nobody")) { try ws.delegate("A", to: "Nobody", by: owner.name) }
    }

    @Test func saveAndReloadRoundTrips() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("bsfj-\(UUID().uuidString)").appendingPathComponent("workspace.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        var ws = try workspace()
        #expect(ws.hasUnsavedChanges)
        #expect(ws.save(to: FileWorkspaceStore(url: url)) == .saved)
        #expect(!ws.hasUnsavedChanges)
        let loaded = try ExecutiveWorkspace.load(from: FileWorkspaceStore(url: url))
        #expect(loaded == ws)
        #expect(loaded?.ledger.verify() == .intact)
    }

    struct FailingStore: WorkspaceStore {
        struct DiskFull: Error {}
        func write(_ data: Data) throws { throw DiskFull() }
        func read() throws -> Data? { nil }
    }

    @Test func failedSaveKeepsTheDraft() throws {
        var ws = try workspace()
        let outcome = ws.save(to: FailingStore())
        guard case .failedDraftKept(let recovery) = outcome else { Issue.record("expected failure"); return }
        #expect(recovery.contains("not lost"))
        #expect(ws.hasUnsavedChanges)
        #expect(ws.items.count == 5)
    }
}

// MARK: - Studio portfolio

@Suite struct StudioPortfolioTests {
    @Test func carryoverMatchesTheRecord() {
        let portfolio = StudioPortfolio.carryover
        #expect(portfolio.projects.count == 6)
        #expect(portfolio.tasks.count == 40)
        #expect(portfolio.tasks(for: "OH-01").count == 11)
        #expect(portfolio.pendingApprovals.map(\.id) == [8, 9])
        #expect(Set(portfolio.tasks.map(\.id)).count == portfolio.tasks.count)
    }

    @Test func externalPostingWaitsForApproval() throws {
        var portfolio = StudioPortfolio.carryover
        #expect(!portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", by: owner).isAllowed)
        #expect(throws: WorkflowError.self) { try portfolio.decide(approval: 8, approve: true, by: exec) }

        try portfolio.decide(approval: 8, approve: true, by: owner, at: start)
        #expect(portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", by: owner).isAllowed)
        #expect(!portfolio.authorizeExternal(.publishExternally, project: "OH-01", by: owner).isAllowed)
        #expect(!portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", by: assistant).isAllowed)
        #expect(throws: WorkflowError.self) { try portfolio.decide(approval: 8, approve: false, by: owner) }
        #expect(portfolio.ledger.verify() == .intact)
    }

    @Test func taskUpdatesAreRecorded() throws {
        var portfolio = StudioPortfolio.carryover
        try portfolio.setTask(13, to: .inProgress, by: assistant, at: start)
        #expect(portfolio.tasks(for: "APP-01", state: .inProgress).map(\.id) == [13])
        #expect(throws: WorkflowError.self) { try portfolio.setTask(13, to: .done, by: viewer) }
        #expect(portfolio.ledger.entries.count == 1)
    }
}

// MARK: - Term governance

@Suite struct TermGovernanceTests {
    @Test func validatesTermIDs() {
        #expect(TermEntry.isValidID("TERM-2026-10-07-RODAMATIC"))
        #expect(!TermEntry.isValidID("TERM-2026-10-07-rodamatic"))
        #expect(!TermEntry.isValidID("TERM-26-10-07-X"))
        #expect(TermEntry.makeID(spelling: "Echo Frequency", date: start) == "TERM-2026-09-21-ECHO-FREQUENCY")
    }

    @Test func rodamaticIsOnHoldLikeTheLedger() throws {
        let record = try #require(TermLedger.current.records["TERM-2026-10-07-RODAMATIC"])
        #expect(record.status == .hold)
        #expect(record.gate == .bad)
        #expect(!record.locked)
        #expect(record.audit.contains { $0.touchpoint == "Registry update" && $0.result == "Blocked" })
    }

    @Test func correctionPackageApprovesAndLocks() throws {
        var ledger = TermLedger.current
        let id = "TERM-2026-10-07-RODAMATIC"
        let evidence = TermEvidence(legalCleared: true, notabilityLinks: ["evidence/rodamatic-brief.pdf"])
        let record = try ledger.resubmit(id, evidence: evidence, at: start)
        #expect(record.status == .approved)
        #expect(record.gate == .good)
        #expect(record.locked)
        #expect(record.version == 2)
        #expect(throws: TermGovernanceError.locked(id)) { try ledger.resubmit(id, evidence: evidence) }

        let misuse = ledger.nonCanonicalUses(in: "The RodaMatic system and Rodamatic core")
        #expect(misuse.map(\.found) == ["RodaMatic"])
        #expect(ledger.dueForRevalidation(at: start).isEmpty)
        #expect(ledger.dueForRevalidation(at: start.addingTimeInterval(200 * 86_400)).count == 1)
    }

    @Test func highExposureIsBlocked() throws {
        var ledger = TermLedger()
        let entry = TermEntry(id: "TERM-2026-11-01-RISKY", spelling: "Risky", meaning: "m", owner: "o",
                              scope: "internal", submitted: start)
        let record = try ledger.submit(entry, evidence: TermEvidence(legalCleared: true, highExposure: true,
                                                                     notabilityLinks: ["x"]), at: start)
        #expect(record.gate == .ugly)
        #expect(record.status == .blocked)
        #expect(throws: TermGovernanceError.duplicate(entry.id)) { try ledger.submit(entry) }
    }
}

// MARK: - Sentinel readiness

@Suite struct ReadinessTests {
    struct Fixed: ReadinessProbe {
        let name: String
        let status: ReadinessStatus
        func run() -> ReadinessResult { ReadinessResult(check: name, status: status, detail: "") }
    }

    @Test func unavailableNeverCountsAsReady() {
        #expect(SentinelReadiness.run([Fixed(name: "a", status: .pass)], at: start).isReady)
        #expect(!SentinelReadiness.run([Fixed(name: "a", status: .pass), Fixed(name: "b", status: .unavailable)],
                                       at: start).isReady)
        #expect(!SentinelReadiness.run([], at: start).isReady)
    }

    @Test func storageProbeReadsTheRealVolume() {
        #expect(StorageProbe(path: NSTemporaryDirectory(), minimumFreeBytes: 1).run().status == .pass)
        #expect(StorageProbe(path: NSTemporaryDirectory(), minimumFreeBytes: .max).run().status == .fail)
        #expect(StorageProbe(path: "/definitely/not/here", minimumFreeBytes: 1).run().status == .unavailable)
    }

    @Test func reportEncodesAsJSON() throws {
        let report = SentinelReadiness.run([Fixed(name: "Storage", status: .pass)], at: start)
        let decoded = try JSONSerialization.jsonObject(with: report.json()) as? [String: Any]
        #expect((decoded?["results"] as? [[String: Any]])?.first?["status"] as? String == "pass")
    }
}

@Suite struct OwnerDecisionTests {
    @Test func theFlagshipProductsStartedTogether() {
        let portfolio = StudioPortfolio.current
        // On Dec 16 one task started in every project; later starts follow it.
        let dec16 = StudioPortfolio.ownerStarts.filter { $0.on.hasPrefix("2026-12-16") }.map(\.task)
        let projects = dec16.compactMap { id in portfolio.tasks.first { $0.id == id }?.projectCode }
        #expect(projects.sorted() == portfolio.projects.map(\.code).sorted())
        for project in portfolio.projects {
            #expect(!portfolio.tasks(for: project.code, state: .inProgress).isEmpty, "\(project.code)")
        }
        // Dec 17: the owner started the OH-01 legal review (O0.2) and the interest workflow (O1.4).
        #expect(portfolio.tasks(for: "OH-01", state: .inProgress).map(\.id) == [33, 34, 38])
        // Each start is ledgered after the two approvals.
        #expect(portfolio.ledger.entries.dropFirst(2).map(\.action)
                == Array(repeating: "task inProgress", count: StudioPortfolio.ownerStarts.count))
    }

    @Test func approvalsUnblockOnlyTheirOwnProjects() {
        let portfolio = StudioPortfolio.current
        let owner = StudioMember(name: ExecutiveWorkflowCore.owner, role: .owner)
        #expect(portfolio.pendingApprovals.isEmpty)
        #expect(portfolio.ledger.entries.prefix(2).map(\.action) == ["approval granted", "approval granted"])
        #expect(portfolio.ledger.verify() == .intact)
        // #8 cleared BRAND-01 and #9 cleared OH-01, for the owner only.
        #expect(portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", by: owner).isAllowed)
        #expect(portfolio.authorizeExternal(.publishExternally, project: "OH-01", by: owner).isAllowed)
        #expect(!portfolio.authorizeExternal(.publishExternally, project: "OH-01", by: assistant).isAllowed)
        // Publishing approvals never unlock payouts.
        #expect(!portfolio.authorizeExternal(.moveMoney, project: "BRAND-01", by: owner).isAllowed)
        #expect(!portfolio.authorizeExternal(.moveMoney, project: "OH-01", by: owner).isAllowed)
        // Projects with no approved review stay blocked.
        for code in ["MUS-01", "INV-01", "TV-01", "APP-01"] {
            #expect(!portfolio.authorizeExternal(.publishExternally, project: code, by: owner).isAllowed, "\(code)")
        }
    }
}

// MARK: - Faraj Release Desk work register

@Suite struct WorkRegisterTests {
    static let fixture = Data("""
    {"source":"Faraj Release Desk","reviewed":"2026-11-13","records":[
     {"id":"FAR-002","name":"Bassam System","last_recorded_state":"PRIVATE PREVIEW","next_acceptance_gate":"Repeat owner acceptance.","recommended_priority":1,"phase":"App acceptance","source_key":"AFFAIRS","source_date":"2026-10-31","current_live_state":"NOT_RECHECKED","external_action_executed":false,"parent_workstream":null},
     {"id":"FAR-013","name":"250 TB Harddrive with Graphic Movement","last_recorded_state":"ARCHIVED","next_acceptance_gate":"Keep archived.","recommended_priority":4,"phase":"Hold","source_key":"AFFAIRS","source_date":"2026-10-31","current_live_state":"NOT_RECHECKED","external_action_executed":false,"parent_workstream":null},
     {"id":"FAR-037","name":"After Hours Republic","last_recorded_state":"PREPARATION / EXTERNAL GATES","next_acceptance_gate":"Verify scene sources.","recommended_priority":3,"phase":"Creative acceptance","source_key":"MANIFEST","source_date":"2026-09-07","current_live_state":"NOT_RECHECKED","external_action_executed":false,"parent_workstream":"Film and television"}
    ]}
    """.utf8)

    @Test func loadsAndGroupsTheRegister() throws {
        let register = try WorkRegister.decode(Self.fixture)
        #expect(register.records.map(\.id) == ["FAR-002", "FAR-013", "FAR-037"])
        #expect(register.maintained.count == 2)
        #expect(register.related.map(\.id) == ["FAR-037"])
        #expect(register.archived.map(\.id) == ["FAR-013"])
        #expect(register.withPriority(1).map(\.name) == ["Bassam System"])
        #expect(register.search("after hours").map(\.id) == ["FAR-037"])
        #expect(register.progress(for: "FAR-002").count == 1)
    }

    @Test func acceptsTheDeskKitsBareArray() throws {
        let array = try JSONSerialization.jsonObject(with: Self.fixture) as! [String: Any]
        let bare = try JSONSerialization.data(withJSONObject: array["records"]!)
        #expect(try WorkRegister.decode(bare).records.count == 3)
    }

    @Test func rejectsBadRegisters() throws {
        let duplicate = String(decoding: Self.fixture, as: UTF8.self).replacingOccurrences(of: "FAR-013", with: "FAR-002")
        #expect(throws: RegisterError.self) { try WorkRegister.decode(Data(duplicate.utf8)) }
        let badPriority = String(decoding: Self.fixture, as: UTF8.self)
            .replacingOccurrences(of: "\"recommended_priority\":4", with: "\"recommended_priority\":7")
        #expect(throws: RegisterError.self) { try WorkRegister.decode(Data(badPriority.utf8)) }
    }

    @Test func missingFileExplainsWhereToPutIt() {
        #expect(throws: RegisterError.self) { try WorkRegister.loadDefault(paths: ["/nonexistent/work_register.json"]) }
        let paths = WorkRegister.searchPaths(environment: ["BASSAM_WORK_REGISTER": "/x.json"], currentDirectory: "/repo", home: "/Users/b")
        #expect(paths == ["/x.json", "/repo/records/work_register.json", "/Users/b/BassamSystem/work_register.json"])
    }

    @Test func progressNotesNeverClaimCompletion() {
        for note in RegisterProgress.sinceReview {
            #expect(note.recordID.hasPrefix("FAR-"))
            #expect(!note.stillNeeds.isEmpty)
        }
    }

    /// Runs only where the owner's private register is present (it is not in git).
    @Test(.enabled(if: FileManager.default.fileExists(atPath: "records/work_register.json")))
    func ownersRegisterMatchesTheDesk() throws {
        let register = try WorkRegister.loadDefault(paths: ["records/work_register.json"])
        #expect(register.records.count == 39)
        #expect(register.maintained.count == 36 && register.related.count == 3)
        #expect(register.externalActionCount == 0)
        #expect([1, 2, 3, 4].map { register.withPriority($0).count } == [8, 10, 11, 10])
        for note in RegisterProgress.sinceReview {
            #expect(register.records.contains { $0.id == note.recordID }, "progress for unknown \(note.recordID)")
        }
    }
}

@Suite struct DeviceHubTests {
    @Test func signingIdentityIsCurrent() {
        #expect(DeviceHub.signing.teamID == "M86Q5S763K")
        #expect(DeviceHub.signing.certificates.count == 3)
        #expect(DeviceHub.signing.validUntil == "2027-08-09")
        #expect(DeviceHub.signing.certificates.allSatisfy { $0.validUntil > "2026-12-06" })
    }

    @Test func nothingClaimsToBeReportingWithoutAReport() {
        #expect(DeviceHub.devices.allSatisfy { $0.connection != .reporting })
        #expect(Set(DeviceHub.devices.map(\.id)).count == DeviceHub.devices.count)
    }
}
