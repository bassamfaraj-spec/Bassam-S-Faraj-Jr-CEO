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
        let entry = ledger.record(actor: "A", action: "note", subject: "X", detail: "Reach me at a@b.co", at: start)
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

// MARK: - Studio registry

@Suite struct StudioRegistryTests {
    @Test func foundingStudiosAreOpen() throws {
        let registry = StudioRegistry.founding(owner: owner, at: start)
        #expect(registry.studios.map(\.code) == ["BSFJ", "BSFJ-SOUND", "BSFJ-SCREEN", "BSFJ-LAB", "BSFJ-MEDIA", "BSFJ-OHIO"])
        let flagship = try #require(registry.studio("BSFJ"))
        #expect(flagship.portfolio.tasks.count == 40)
        #expect(registry.studio("BSFJ-SOUND")?.portfolio.tasks.count == StudioKind.music.starterTasks.count)
        #expect(registry.ledger.verify() == .intact)
    }

    @Test func ownerOpensANewStudioWithAStarterPlan() throws {
        var registry = StudioRegistry()
        let studio = try registry.open(name: "Nova Sound  Studio!", kind: .music, by: owner, at: start)
        #expect(studio.code == "NOVA-SOUND-STUDIO")
        #expect(studio.portfolio.tasks.map(\.title) == StudioKind.music.starterTasks)
        #expect(studio.portfolio.pendingApprovals.count == 1)
        #expect(!studio.portfolio.authorizeExternal(.publishExternally, project: "NOVA-SOUND-STUDIO-01", by: owner).isAllowed)
        #expect(registry.ledger.entries.last?.action == "studio opened")
    }

    @Test func onlyTheOwnerOpensValidUniqueStudios() throws {
        var registry = StudioRegistry()
        #expect(throws: StudioRegistryError.self) { try registry.open(name: "X", kind: .film, by: exec) }
        #expect(throws: StudioRegistryError.emptyName) { try registry.open(name: "  ", kind: .film, by: owner) }
        #expect(throws: StudioRegistryError.invalidCode("bad code")) {
            try registry.open(name: "X", kind: .film, code: "bad code", by: owner)
        }
        try registry.open(name: "Screen", kind: .film, by: owner)
        #expect(throws: StudioRegistryError.duplicate("SCREEN")) { try registry.open(name: "screen", kind: .film, by: owner) }
    }

    @Test func studiosApproveAndUnlockIndependently() throws {
        var registry = StudioRegistry.founding(owner: owner, at: start)
        try registry.update("BSFJ-SOUND", by: owner, at: start) { try $0.decide(approval: 1, approve: true, by: owner) }
        let sound = try #require(registry.studio("BSFJ-SOUND"))
        let screen = try #require(registry.studio("BSFJ-SCREEN"))
        #expect(sound.portfolio.authorizeExternal(.publishExternally, project: "BSFJ-SOUND-01", by: owner).isAllowed)
        #expect(!screen.portfolio.authorizeExternal(.publishExternally, project: "BSFJ-SCREEN-01", by: owner).isAllowed)
        #expect(throws: StudioRegistryError.unknown("NOPE")) { try registry.update("NOPE", by: owner) { _ in } }
    }
}
