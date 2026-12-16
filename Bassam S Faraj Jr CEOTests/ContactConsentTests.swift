//
//  ContactConsentTests.swift
//  Bassam S Faraj Jr CEOTests
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import Bassam_S_Faraj_Jr_CEO

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let owner = StudioMember(name: "Bassam S Faraj Jr", role: .owner)
private let exec = StudioMember(name: "Chief of Staff", role: .executive)
private let assistant = StudioMember(name: "Studio Assistant", role: .assistant)
private let viewer = StudioMember(name: "Observer", role: .viewer)

private func consent(_ purpose: ConsentPurpose = .collaboration, _ channel: ContactChannel = .email,
                     evidence: String = "reply 2026-12-16-001", expires: Date? = nil) -> ConsentRecord {
    ConsentRecord(purpose: purpose, channel: channel, grantedAt: t0, source: "Collaboration invitation reply",
                  evidence: evidence, expiresAt: expires)
}

@Suite struct ContactConsentTests {
    func book() throws -> ContactBook {
        var book = ContactBook()
        try book.add(id: "C1", name: "Pat Example", project: "BRAND-01", addresses: [.email: "pat@example.com"],
                     consents: [consent()], by: assistant, at: t0)
        return book
    }

    @Test func newContactsWaitForAnOwnerOrExecutiveReview() throws {
        var book = try book()
        #expect(book.awaitingReview.map(\.id) == ["C1"])
        #expect(!book.mayContact("C1", for: .collaboration, on: .email, at: t0).isAllowed)
        #expect(throws: WorkflowError.self) { try book.review("C1", approve: true, by: assistant, at: t0) }
        try book.review("C1", approve: true, by: exec, at: t0)
        #expect(book.mayContact("C1", for: .collaboration, on: .email, at: t0).isAllowed)
        #expect(book.awaitingReview.isEmpty)
    }

    @Test func rejectedContactsAreNeverContacted() throws {
        var book = try book()
        try book.review("C1", approve: false, by: owner, at: t0)
        #expect(!book.mayContact("C1", for: .collaboration, on: .email, at: t0).isAllowed)
        #expect(throws: WorkflowError.self) { try book.review("C1", approve: true, by: owner, at: t0) }
    }

    @Test func aConsentCoversOnlyItsPurposeAndChannel() throws {
        var book = try book()
        try book.review("C1", approve: true, by: owner, at: t0)
        #expect(!book.mayContact("C1", for: .launchUpdates, on: .email, at: t0).isAllowed)
        #expect(!book.mayContact("C1", for: .collaboration, on: .instagram, at: t0).isAllowed)
    }

    @Test func contactsNeedConsentEvidenceAndAnAddress() {
        var book = ContactBook()
        let email: [ContactChannel: String] = [.email: "a@example.com"]
        #expect(throws: WorkflowError.self) {
            try book.add(id: "C2", name: "No consent", project: "OH-01", addresses: email, consents: [], by: assistant, at: t0)
        }
        #expect(throws: WorkflowError.self) {
            try book.add(id: "C3", name: "No evidence", project: "OH-01", addresses: email,
                         consents: [consent(.talentInterest, evidence: " ")], by: assistant, at: t0)
        }
        #expect(throws: WorkflowError.self) {
            try book.add(id: "C4", name: "No address", project: "BRAND-01", addresses: email,
                         consents: [consent(.collaboration, .instagram)], by: assistant, at: t0)
        }
        #expect(throws: WorkflowError.self) {
            try book.add(id: "C5", name: "Viewer", project: "BRAND-01", addresses: email, consents: [consent()], by: viewer, at: t0)
        }
        #expect(book.contacts.isEmpty)
    }

    @Test func aWithdrawalAppliesAtOnceWhoeverRecordsIt() throws {
        var book = try book()
        try book.review("C1", approve: true, by: owner, at: t0)
        try book.withdraw("C1", by: viewer, at: t0.addingTimeInterval(60))
        #expect(book.mayContact("C1", for: .collaboration, on: .email, at: t0.addingTimeInterval(30)).isAllowed)
        #expect(!book.mayContact("C1", for: .collaboration, on: .email, at: t0.addingTimeInterval(60)).isAllowed)
    }

    @Test func anExpiredConsentNoLongerCounts() throws {
        var book = ContactBook()
        try book.add(id: "C6", name: "Fan", project: "BRAND-01", addresses: [.email: "fan@example.com"],
                     consents: [consent(.launchUpdates, expires: t0.addingTimeInterval(86_400))], by: assistant, at: t0)
        try book.review("C6", approve: true, by: owner, at: t0)
        #expect(book.mayContact("C6", for: .launchUpdates, on: .email, at: t0.addingTimeInterval(3_600)).isAllowed)
        #expect(!book.mayContact("C6", for: .launchUpdates, on: .email, at: t0.addingTimeInterval(86_400)).isAllowed)
    }

    @Test func theLedgerKeepsAddressesOut() throws {
        var book = try book()
        try book.review("C1", approve: true, by: owner, note: "Confirmed with pat@example.com", at: t0)
        let text = book.ledger.entries.map { "\($0.subject) \($0.detail)" }.joined(separator: " ")
        #expect(!text.contains("pat@example.com"))
        #expect(book.ledger.entries.map(\.action) == ["contact added", "contact approved"])
        #expect(book.ledger.verify() == .intact)
    }

    @Test func outreachAlsoNeedsTheProjectApproval() throws {
        var book = try book()
        try book.review("C1", approve: true, by: owner, at: t0)
        // Before approval #8 the BRAND-01 project may not reach anyone.
        #expect(!StudioPortfolio.carryover.authorizeOutreach(to: "C1", in: book, for: .collaboration, on: .email,
                                                             by: owner, at: t0).isAllowed)
        #expect(StudioPortfolio.current.authorizeOutreach(to: "C1", in: book, for: .collaboration, on: .email,
                                                          by: owner, at: t0).isAllowed)
        // Assistants prepare; they never send.
        #expect(!StudioPortfolio.current.authorizeOutreach(to: "C1", in: book, for: .collaboration, on: .email,
                                                           by: assistant, at: t0).isAllowed)
    }
}
