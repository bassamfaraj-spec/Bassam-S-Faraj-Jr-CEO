//
//  InterestFormTests.swift
//  Bassam S Faraj Jr CEOTests
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import Bassam_S_Faraj_Jr_CEO

private let t0 = Date(timeIntervalSince1970: 1_798_000_000)
private let day: TimeInterval = 86_400
private let owner = StudioMember(name: ExecutiveWorkflowCore.owner, role: .owner)
private let exec = StudioMember(name: "Chief of Staff", role: .executive)
private let agent = StudioMember(name: "Studio Assistant", role: .assistant)
private let viewer = StudioMember(name: "Observer", role: .viewer)
/// OH-01 holds the owner's approval for its public launch (#9).
private let portfolio = StudioPortfolio.current

private let draftNotice = PrivacyNotice(version: "test-draft", text: "Write to {contact address} to withdraw.", retentionDays: 365)
private let finalNotice = PrivacyNotice(version: "test-1", text: "Write to privacy@example.com to withdraw.", retentionDays: 365)

private func answers(_ email: String = "pat@example.com", note: String = "", updates: Bool = false,
                     roles: [String] = []) -> InterestAnswers {
    InterestAnswers(kind: .talent, name: "Pat Example", email: email, region: .centralOhio, roleFamilies: roles,
                    note: note, isAdult: true, agreesToFollowUp: true, wantsUpdates: updates)
}

/// A form with a reviewed notice, opened by the owner.
private func openForm(roles: [String] = ["Software and data"]) throws -> InterestForm {
    var form = InterestForm(notice: finalNotice, roleFamilies: roles)
    try form.recordCounselReview(reviewer: "Example Law LLP", reference: "Memo 2027-01-05", by: owner, at: t0)
    try form.open(by: owner, portfolio: portfolio, at: t0)
    return form
}

@Suite struct InterestFormTests {
    @Test func theFormStaysClosedUntilCounselsReviewAndTheOwnerOpensIt() throws {
        var form = InterestForm(notice: draftNotice)
        #expect(form.state == .draft)
        #expect(form.openingProblems(in: portfolio)
                == ["Fill in {contact address} in the notice.", "Record counsel's review of notice test-draft."])
        #expect(form.openingProblems(in: .carryover).contains("OH-01 needs the owner's approval for its public launch."))
        #expect(throws: InterestFormError.closed) { try form.submit(answers(), at: t0) }
        #expect(throws: WorkflowError.self) { try form.open(by: owner, portfolio: portfolio, at: t0) }
        #expect(throws: WorkflowError.self) {
            try form.recordCounselReview(reviewer: "Example Law LLP", reference: "Memo", by: owner, at: t0)  // blanks left
        }

        try form.revise(notice: finalNotice, by: agent, at: t0)
        #expect(throws: WorkflowError.self) {
            try form.recordCounselReview(reviewer: "Example Law LLP", reference: "Memo", by: exec, at: t0)
        }
        try form.recordCounselReview(reviewer: "Example Law LLP", reference: "Memo 2027-01-05", by: owner, at: t0)
        #expect(form.openingProblems(in: portfolio).isEmpty)
        #expect(throws: WorkflowError.self) { try form.open(by: agent, portfolio: portfolio, at: t0) }

        var directory = OperatorDirectory()
        try directory.enroll(owner, passphrase: "orbit-ember-26-launch", iterations: 1_000, at: t0)
        let session = try directory.signIn(owner.name, passphrase: "orbit-ember-26-launch", at: t0)
        try form.open(session: session, in: directory, portfolio: portfolio, at: t0)
        #expect(form.state == .open)
        #expect(form.summary(at: t0).counselReviewed)
    }

    @Test func aNewNoticeNeedsANewReviewAndClosesTheForm() throws {
        var form = try openForm()
        let changed = PrivacyNotice(version: "test-2", text: finalNotice.text + " We keep answers for a year.", retentionDays: 365)
        try form.revise(notice: changed, by: agent, at: t0 + day)
        #expect(form.state == .closed)
        #expect(form.counselReview == nil)
        #expect(throws: InterestFormError.closed) { try form.submit(answers(), at: t0 + day) }
        #expect(form.openingProblems(in: portfolio) == ["Record counsel's review of notice test-2."])

        var other = try openForm()
        try other.close(by: viewer, reason: "Pause while the copy is checked", at: t0)
        #expect(other.state == .closed)
        try other.open(by: owner, portfolio: portfolio, at: t0)  // the same reviewed notice: the owner may reopen
        #expect(other.state == .open)
    }

    @Test func onlyAdultsWhoTickTheAgreementCanSend() throws {
        var form = try openForm()
        var a = answers()
        a.isAdult = false
        #expect(throws: InterestFormError.needsAdult) { try form.submit(a, at: t0) }
        a = answers()
        a.agreesToFollowUp = false
        #expect(throws: InterestFormError.needsAgreement) { try form.submit(a, at: t0) }
        #expect(throws: InterestFormError.self) { try form.submit(answers("not-an-address"), at: t0) }
        a = answers()
        a.name = "   "
        #expect(throws: InterestFormError.self) { try form.submit(a, at: t0) }
        #expect(throws: InterestFormError.self) { try form.submit(answers(roles: ["Astronaut"]), at: t0) }
        #expect(throws: InterestFormError.self) {
            try form.submit(answers(note: String(repeating: "n", count: InterestForm.noteLimit + 1)), at: t0)
        }
        // A blank form starts with every box unticked.
        let blank = InterestAnswers(kind: .community, name: "Sam", email: "sam@example.com")
        #expect(!blank.isAdult && !blank.agreesToFollowUp && !blank.wantsUpdates)
        #expect(form.submissions.isEmpty && form.book.contacts.isEmpty)
    }

    @Test func eachSubmissionBecomesAContactWhoseConsentsCiteIt() throws {
        var form = try openForm()
        let receipt = try form.submit(answers(note: "Reach me on 614-555-0123 any time.", updates: true,
                                              roles: ["Software and data"]), at: t0)
        #expect(receipt.reference == "EOI-0001")
        #expect(receipt.agreedTo == [.talentInterest, .launchUpdates])
        #expect(form.submissions.first?.note == "Reach me on [PHONE] any time.")

        let contact = try #require(form.book.contacts.first)
        #expect(contact.project == "OH-01")
        #expect(contact.review == .pending)
        #expect(contact.consents.map(\.purpose) == [.talentInterest, .launchUpdates])
        #expect(contact.consents.allSatisfy { $0.evidence == "submission EOI-0001" && $0.source.contains("notice test-1") })
        #expect(contact.consents.allSatisfy { $0.expiresAt == t0 + 365 * day })

        // Follow-up waits for a review, then needs the matching consent.
        #expect(!portfolio.authorizeOutreach(to: "EOI-0001", in: form.book, for: .talentInterest, on: .email, by: owner, at: t0).isAllowed)
        try form.review("EOI-0001", approve: true, by: exec, at: t0)
        #expect(portfolio.authorizeOutreach(to: "EOI-0001", in: form.book, for: .talentInterest, on: .email, by: owner, at: t0).isAllowed)
        #expect(portfolio.authorizeOutreach(to: "EOI-0001", in: form.book, for: .launchUpdates, on: .email, by: owner, at: t0).isAllowed)

        // The same address again gets its own reference; the form never says who is on file.
        let again = try form.submit(answers(), at: t0 + day)
        #expect(again.reference == "EOI-0002")
        #expect(again.agreedTo == [.talentInterest])
        try form.review("EOI-0002", approve: true, by: owner, at: t0 + day)
        #expect(!portfolio.authorizeOutreach(to: "EOI-0002", in: form.book, for: .launchUpdates, on: .email, by: owner, at: t0 + day).isAllowed)
    }

    @Test func aWithdrawalAppliesAtOnceWhoeverRecordsIt() throws {
        var form = try openForm()
        try form.submit(answers(updates: true), at: t0)
        try form.review("EOI-0001", approve: true, by: owner, at: t0)
        let covered = try form.withdraw(email: "PAT@example.com ", by: viewer, at: t0 + day)
        #expect(covered == 1)
        #expect(!portfolio.authorizeOutreach(to: "EOI-0001", in: form.book, for: .talentInterest, on: .email, by: owner, at: t0 + day).isAllowed)
        #expect(!portfolio.authorizeOutreach(to: "EOI-0001", in: form.book, for: .launchUpdates, on: .email, by: owner, at: t0 + day).isAllowed)
        #expect(form.summary(at: t0 + day).withdrawn == 1)
    }

    @Test func deletionAndRetentionLeaveNoPersonalDataBehind() throws {
        var form = try openForm()
        try form.submit(answers("first@example.com", note: "First note"), at: t0)
        try form.submit(answers("second@example.com"), at: t0 + 10 * day)
        #expect(form.expired(at: t0 + 364 * day).isEmpty)
        #expect(form.expired(at: t0 + 366 * day) == ["EOI-0001"])
        #expect(throws: WorkflowError.self) { try form.eraseExpired(by: viewer, at: t0 + 366 * day) }
        let erased = try form.eraseExpired(by: agent, at: t0 + 366 * day)
        #expect(erased == ["EOI-0001"])
        #expect(form.submissions.map(\.id) == ["EOI-0002"])
        #expect(form.book.contacts.map(\.id) == ["EOI-0002"])

        try form.erase("EOI-0002", by: agent, reason: "Deletion requested by second@example.com", at: t0 + 367 * day)
        #expect(form.submissions.isEmpty && form.book.contacts.isEmpty)
        let summary = form.summary(at: t0 + 367 * day)
        #expect(summary.erased == 2 && summary.held == 0)

        #expect(form.ledger.verify() == .intact && form.book.ledger.verify() == .intact)
        for entry in form.ledger.entries + form.book.ledger.entries {
            #expect(!entry.detail.contains("Pat"))
            #expect(!entry.detail.contains("example.com"))
            #expect(!entry.detail.contains("First note"))
        }
    }
}
