//
//  OperatorAuthTests.swift
//  Bassam S Faraj Jr CEOTests
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import Bassam_S_Faraj_Jr_CEO

private let t0 = Date(timeIntervalSince1970: 1_796_000_000)
/// Test credentials use few rounds to stay fast; real ones use the default.
private let fast = 1_000
private let ownerMember = StudioMember(name: "Bassam S Faraj Jr", role: .owner)
private let execMember = StudioMember(name: "Chief of Staff", role: .executive)
private let assistantMember = StudioMember(name: "Studio Assistant", role: .assistant)
private let ownerPass = "orbit-ember-26-launch"
private let staffPass = "chief-of-staff-passphrase"

private func hex(_ bytes: [UInt8]) -> String { bytes.map { String(format: "%02x", $0) }.joined() }

private func directoryWithOwner() throws -> OperatorDirectory {
    var directory = OperatorDirectory()
    try directory.enroll(ownerMember, passphrase: ownerPass, iterations: fast, at: t0)
    return directory
}

@Suite struct OperatorAuthTests {
    @Test func hashingMatchesPublishedVectors() {
        // RFC 4231 test case 2, and PBKDF2-HMAC-SHA256 vectors checked against Python's hashlib.
        #expect(hex(HMACSHA256.mac(key: Array("Jefe".utf8), message: Array("what do ya want for nothing?".utf8)))
                == "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843")
        let password = Array("password".utf8), salt = Array("salt".utf8)
        #expect(hex(PBKDF2.sha256(password: password, salt: salt, iterations: 1, length: 32))
                == "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b")
        #expect(hex(PBKDF2.sha256(password: password, salt: salt, iterations: 2, length: 32))
                == "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43")
        #expect(hex(PBKDF2.sha256(password: password, salt: salt, iterations: 4096, length: 32))
                == "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a")
        #expect(hex(PBKDF2.sha256(password: Array("passwordPASSWORDpassword".utf8),
                                  salt: Array("saltSALTsaltSALTsaltSALTsaltSALTsalt".utf8),
                                  iterations: 4096, length: 40))
                == "348c89dbcbd32b2f32d814b8116e84cf2b17347ebc1800181c4e2a1fb8dd53e1c635518c7dac47e9")
    }

    @Test func passphrasesAreNeverStored() throws {
        let first = try OperatorCredential(passphrase: ownerPass, iterations: fast)
        let second = try OperatorCredential(passphrase: ownerPass, iterations: fast)
        #expect(first.matches(ownerPass))
        #expect(!first.matches(ownerPass + "!"))
        #expect(first.salt != second.salt && first.hash != second.hash)
        #expect(throws: OperatorAuthError.weakPassphrase(minimum: 12)) {
            try OperatorCredential(passphrase: "too short", iterations: fast)
        }
        #expect(OperatorCredential.defaultIterations >= 100_000)

        // Saved and reloaded, the directory keeps its operators and ledger but no passphrase or session.
        var directory = try directoryWithOwner()
        let session = try directory.signIn(ownerMember.name, passphrase: ownerPass, at: t0)
        let saved = try JSONEncoder().encode(directory)
        let text = String(decoding: saved, as: UTF8.self)
        #expect(!text.contains(ownerPass) && !text.contains(session.token))
        var reloaded = try JSONDecoder().decode(OperatorDirectory.self, from: saved)
        #expect(throws: OperatorAuthError.sessionNotRecognized) { try reloaded.verify(session, at: t0) }
        let fresh = try reloaded.signIn(ownerMember.name, passphrase: ownerPass, at: t0)
        #expect(try reloaded.verify(fresh, at: t0) == ownerMember)
        #expect(reloaded.ledger.verify() == .intact)
    }

    @Test func onlyTheOwnerStartsAndGrowsTheDirectory() throws {
        var empty = OperatorDirectory()
        #expect(throws: OperatorAuthError.self) {
            try empty.enroll(assistantMember, passphrase: staffPass, iterations: fast, at: t0)
        }
        var directory = try directoryWithOwner()
        #expect(throws: OperatorAuthError.self) {
            try directory.enroll(execMember, passphrase: staffPass, iterations: fast, at: t0)
        }
        let owner = try directory.signIn(ownerMember.name, passphrase: ownerPass, at: t0)
        try directory.enroll(assistantMember, passphrase: staffPass, iterations: fast, approvedBy: owner, at: t0)
        let assistant = try directory.signIn(assistantMember.name, passphrase: staffPass, at: t0)
        #expect(throws: OperatorAuthError.self) {
            try directory.enroll(execMember, passphrase: staffPass, iterations: fast, approvedBy: assistant, at: t0)
        }
        #expect(throws: OperatorAuthError.alreadyEnrolled(assistantMember.name)) {
            try directory.enroll(assistantMember, passphrase: staffPass, iterations: fast, approvedBy: owner, at: t0)
        }
        #expect(directory.operators.map(\.name) == ["Bassam S Faraj Jr", "Studio Assistant"])
        #expect(directory.ledger.verify() == .intact)
    }

    @Test func sessionsExpireAndCannotBeForged() throws {
        var directory = try directoryWithOwner()
        let session = try directory.signIn("  bassam s faraj jr ", passphrase: ownerPass, at: t0)
        #expect(session.token.count == 64 && session.member == ownerMember)
        #expect(try directory.verify(session, at: t0.addingTimeInterval(60 * 60)) == ownerMember)
        #expect(throws: OperatorAuthError.sessionExpired) {
            try directory.verify(session, at: t0.addingTimeInterval(OperatorDirectory.sessionLength))
        }
        let forged = OperatorSession(member: ownerMember, token: String(repeating: "a", count: 64),
                                     issuedAt: t0, expiresAt: t0.addingTimeInterval(3_600))
        #expect(throws: OperatorAuthError.sessionNotRecognized) { try directory.verify(forged, at: t0) }
        let stretched = OperatorSession(member: ownerMember, token: session.token, issuedAt: t0,
                                        expiresAt: t0.addingTimeInterval(OperatorDirectory.sessionLength * 10))
        #expect(throws: OperatorAuthError.sessionNotRecognized) { try directory.verify(stretched, at: t0) }
        let second = try directory.signIn(ownerMember.name, passphrase: ownerPass, at: t0)
        #expect(second.token != session.token)
        directory.signOut(session, at: t0)
        #expect(throws: OperatorAuthError.sessionNotRecognized) { try directory.verify(session, at: t0) }
        #expect(try directory.verify(second, at: t0) == ownerMember)
    }

    @Test func repeatedFailuresLockTheOperatorOut() throws {
        var directory = try directoryWithOwner()
        for attempt in 1...OperatorDirectory.maxFailedAttempts {
            #expect(throws: OperatorAuthError.self) {
                try directory.signIn(ownerMember.name, passphrase: "wrong passphrase \(attempt)", at: t0)
            }
        }
        let until = t0.addingTimeInterval(OperatorDirectory.lockoutLength)
        #expect(throws: OperatorAuthError.lockedOut(until: until)) {
            try directory.signIn(ownerMember.name, passphrase: ownerPass, at: t0.addingTimeInterval(60))
        }
        _ = try directory.signIn(ownerMember.name, passphrase: ownerPass, at: until)
        #expect(throws: OperatorAuthError.invalidCredentials) {
            try directory.signIn("Someone Else", passphrase: ownerPass, at: until)
        }
        let actions = directory.ledger.entries.map(\.action)
        #expect(actions.filter { $0 == "sign-in failed" }.count == OperatorDirectory.maxFailedAttempts)
        #expect(actions.contains("locked out") && actions.contains("sign-in refused") && actions.contains("signed in"))
        #expect(directory.ledger.verify() == .intact)
    }

    @Test func approvalsNeedASignedInOwner() throws {
        var directory = try directoryWithOwner()
        let owner = try directory.signIn(ownerMember.name, passphrase: ownerPass, at: t0)
        try directory.enroll(execMember, passphrase: staffPass, iterations: fast, approvedBy: owner, at: t0)
        let executive = try directory.signIn(execMember.name, passphrase: staffPass, at: t0)
        var portfolio = StudioPortfolio.carryover

        #expect(throws: WorkflowError.self) {
            try portfolio.decide(approval: 8, approve: true, session: executive, in: directory, at: t0)
        }
        #expect(throws: OperatorAuthError.sessionExpired) {
            try portfolio.decide(approval: 8, approve: true, session: owner, in: directory,
                                 at: t0.addingTimeInterval(OperatorDirectory.sessionLength + 1))
        }
        try portfolio.decide(approval: 8, approve: true, session: owner, in: directory, at: t0)
        #expect(portfolio.pendingApprovals.map(\.id) == [9])
        #expect(portfolio.ledger.entries.last?.actor == ownerMember.name)
    }

    @Test func payoutsNeedTheirOwnApprovalAndAFreshSignIn() throws {
        var directory = try directoryWithOwner()
        let owner = try directory.signIn(ownerMember.name, passphrase: ownerPass, at: t0)
        try directory.enroll(assistantMember, passphrase: staffPass, iterations: fast, approvedBy: owner, at: t0)
        let assistant = try directory.signIn(assistantMember.name, passphrase: staffPass, at: t0)

        // A publishing approval never unlocks payouts.
        var portfolio = StudioPortfolio.carryover
        try portfolio.decide(approval: 8, approve: true, session: owner, in: directory, at: t0)
        #expect(portfolio.authorizeExternal(.publishExternally, project: "BRAND-01", session: owner, in: directory, at: t0).isAllowed)
        #expect(!portfolio.authorizeExternal(.moveMoney, project: "BRAND-01", session: owner, in: directory, at: t0).isAllowed)

        // A payout approval does, for the owner, within five minutes of signing in.
        var payouts = StudioPortfolio(projects: StudioPortfolio.carryover.projects, tasks: [], approvals: [
            ApprovalRequest(id: 1, projectCode: "BRAND-01", title: "Payout review",
                            detail: "Review the payee, amount and evidence before any payout.",
                            state: .pending, permits: [.moveMoney]),
        ])
        #expect(!payouts.authorizeExternal(.moveMoney, project: "BRAND-01", session: owner, in: directory, at: t0).isAllowed)
        try payouts.decide(approval: 1, approve: true, session: owner, in: directory, at: t0)
        #expect(payouts.authorizeExternal(.moveMoney, project: "BRAND-01", session: owner, in: directory,
                                          at: t0.addingTimeInterval(60)).isAllowed)
        #expect(!payouts.authorizeExternal(.moveMoney, project: "BRAND-01", session: owner, in: directory,
                                           at: t0.addingTimeInterval(OperatorDirectory.payoutSignInWindow + 1)).isAllowed)
        #expect(!payouts.authorizeExternal(.publishExternally, project: "BRAND-01", session: owner, in: directory, at: t0).isAllowed)
        #expect(!payouts.authorizeExternal(.moveMoney, project: "BRAND-01", session: assistant, in: directory, at: t0).isAllowed)
    }
}
