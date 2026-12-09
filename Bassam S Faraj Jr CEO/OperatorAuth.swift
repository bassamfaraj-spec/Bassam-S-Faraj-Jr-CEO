//
//  OperatorAuth.swift
//  Bassam S Faraj Jr CEO
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

// MARK: - Authenticated operators
//
// The first Studio launch blocker in BSFJ-STUDIO-P0-AUDIT.md: approvals and
// payout controls trusted whoever claimed to be the operator. Here an operator
// signs in with a passphrase that is checked against a salted
// PBKDF2-HMAC-SHA256 hash and receives a session that expires. Approvals and
// payout checks accept only a live session issued by the directory. Repeated
// failed sign-ins lock the operator out for a while, and every enrolment,
// sign-in and lockout goes to the directory's tamper-evident ledger. The
// passphrase itself is never stored.

/// A stored, salted hash of an operator's passphrase.
public struct OperatorCredential: Codable, Equatable, Sendable {
    /// PBKDF2 rounds for new credentials. Each stored credential keeps its own
    /// count, so this can rise later without breaking existing ones.
    public static let defaultIterations = 120_000
    public static let minimumLength = 12

    public let salt: [UInt8]
    public let iterations: Int
    public let hash: [UInt8]

    /// Hashes a new passphrase with a fresh random salt.
    public init(passphrase: String, iterations: Int = OperatorCredential.defaultIterations) throws {
        guard passphrase.count >= Self.minimumLength else {
            throw OperatorAuthError.weakPassphrase(minimum: Self.minimumLength)
        }
        guard iterations >= 1 else { throw OperatorAuthError.invalidSetting("iterations must be at least 1") }
        salt = SecureRandom.bytes(16)
        self.iterations = iterations
        hash = PBKDF2.sha256(password: Self.encode(passphrase), salt: salt, iterations: iterations, length: 32)
    }

    /// Whether a passphrase matches, compared in constant time.
    public func matches(_ passphrase: String) -> Bool {
        guard iterations >= 1, !hash.isEmpty else { return false }
        let candidate = PBKDF2.sha256(password: Self.encode(passphrase), salt: salt,
                                      iterations: iterations, length: hash.count)
        return SecureRandom.constantTimeEqual(candidate, hash)
    }

    /// The same passphrase typed with composed or decomposed accents gives the same bytes.
    private static func encode(_ passphrase: String) -> [UInt8] {
        Array(passphrase.precomposedStringWithCanonicalMapping.utf8)
    }
}

/// A signed-in operator. Only the directory that issued it accepts it.
public struct OperatorSession: Equatable, Sendable {
    public let member: StudioMember
    /// 256-bit random bearer token.
    public let token: String
    public let issuedAt: Date
    public let expiresAt: Date

    public func isLive(at now: Date) -> Bool { now >= issuedAt && now < expiresAt }
}

public enum OperatorAuthError: Error, Equatable, CustomStringConvertible {
    case weakPassphrase(minimum: Int)
    case invalidSetting(String)
    case alreadyEnrolled(String)
    case enrolmentNotAllowed(String)
    /// The same answer for an unknown name and a wrong passphrase.
    case invalidCredentials
    case lockedOut(until: Date)
    case sessionNotRecognized
    case sessionExpired
    case signInTooOld(minutes: Int)

    public var description: String {
        switch self {
        case .weakPassphrase(let minimum): return "Use a passphrase of at least \(minimum) characters."
        case .invalidSetting(let detail): return detail
        case .alreadyEnrolled(let name): return "\(name) is already an operator."
        case .enrolmentNotAllowed(let reason): return reason
        case .invalidCredentials: return "That name and passphrase don't match."
        case .lockedOut(let until):
            return "Too many failed sign-ins. Try again after \(ISO8601DateFormatter().string(from: until))."
        case .sessionNotRecognized: return "This session isn't recognized. Sign in again."
        case .sessionExpired: return "This session has expired. Sign in again."
        case .signInTooOld(let minutes): return "Sign in again: this needs a sign-in from the last \(minutes) minutes."
        }
    }
}

/// The operators who may act in the studio, their credentials and live sessions.
/// Saving it (it is `Codable`) keeps the operators and the ledger; sessions
/// live only in memory and end when the app does.
public struct OperatorDirectory: Codable, Sendable {
    public static let sessionLength: TimeInterval = 8 * 60 * 60
    public static let maxFailedAttempts = 5
    public static let lockoutLength: TimeInterval = 15 * 60
    /// Payout controls need a sign-in at least this recent.
    public static let payoutSignInWindow: TimeInterval = 5 * 60

    struct Account: Codable, Equatable, Sendable {
        var member: StudioMember
        var credential: OperatorCredential
        var failedAttempts = 0
        var lockedUntil: Date?
    }

    private var accounts: [String: Account] = [:]
    private var sessions: [String: OperatorSession] = [:]
    public private(set) var ledger = DecisionLedger()

    private enum CodingKeys: String, CodingKey { case accounts, ledger }

    /// Checked when a name is unknown, so that answer takes as long as a wrong passphrase.
    private static let decoy = try! OperatorCredential(passphrase: "decoy credential, never matches")

    public init() {}

    public var operators: [StudioMember] { accounts.values.map(\.member).sorted { $0.name < $1.name } }

    /// Adds an operator. The first one must be the owner, and after that only
    /// a signed-in owner may add anyone.
    public mutating func enroll(_ member: StudioMember, passphrase: String,
                                iterations: Int = OperatorCredential.defaultIterations,
                                approvedBy owner: OperatorSession? = nil, at now: Date = Date()) throws {
        let key = Self.key(member.name)
        guard accounts[key] == nil else { throw OperatorAuthError.alreadyEnrolled(member.name) }
        let actor: String
        if accounts.isEmpty {
            guard member.role == .owner else {
                throw OperatorAuthError.enrolmentNotAllowed("The first operator must be the owner.")
            }
            actor = member.name
        } else {
            guard let owner else {
                throw OperatorAuthError.enrolmentNotAllowed("A signed-in owner must add new operators.")
            }
            let enroller = try verify(owner, at: now)
            guard enroller.role == .owner else {
                throw OperatorAuthError.enrolmentNotAllowed("Only the owner adds operators.")
            }
            actor = enroller.name
        }
        let credential = try OperatorCredential(passphrase: passphrase, iterations: iterations)
        accounts[key] = Account(member: member, credential: credential)
        ledger.record(actor: actor, action: "operator enrolled", subject: "operator-\(key)",
                      detail: "\(member.name) as \(member.role.rawValue)", at: now)
    }

    /// Signs an operator in. A wrong passphrase counts toward a lockout.
    public mutating func signIn(_ name: String, passphrase: String, at now: Date = Date()) throws -> OperatorSession {
        sessions = sessions.filter { $0.value.isLive(at: now) }
        let key = Self.key(name)
        guard var account = accounts[key] else {
            _ = Self.decoy.matches(passphrase)
            ledger.record(actor: "unknown", action: "sign-in failed", subject: "operator-unknown", at: now)
            throw OperatorAuthError.invalidCredentials
        }
        if let until = account.lockedUntil, now < until {
            ledger.record(actor: account.member.name, action: "sign-in refused", subject: "operator-\(key)",
                          detail: "locked out", at: now)
            throw OperatorAuthError.lockedOut(until: until)
        }
        guard account.credential.matches(passphrase) else {
            account.failedAttempts += 1
            var error = OperatorAuthError.invalidCredentials
            var action = "sign-in failed"
            if account.failedAttempts >= Self.maxFailedAttempts {
                let until = now.addingTimeInterval(Self.lockoutLength)
                account.lockedUntil = until
                account.failedAttempts = 0
                error = .lockedOut(until: until)
                action = "locked out"
            }
            accounts[key] = account
            ledger.record(actor: account.member.name, action: action, subject: "operator-\(key)", at: now)
            throw error
        }
        account.failedAttempts = 0
        account.lockedUntil = nil
        accounts[key] = account
        let session = OperatorSession(member: account.member, token: SecureRandom.hex(32), issuedAt: now,
                                      expiresAt: now.addingTimeInterval(Self.sessionLength))
        sessions[session.token] = session
        ledger.record(actor: account.member.name, action: "signed in", subject: "operator-\(key)", at: now)
        return session
    }

    /// The member behind a live session this directory issued.
    public func verify(_ session: OperatorSession, at now: Date = Date()) throws -> StudioMember {
        guard let issued = sessions[session.token], issued == session,
              let account = accounts[Self.key(issued.member.name)], account.member == issued.member else {
            throw OperatorAuthError.sessionNotRecognized
        }
        guard issued.isLive(at: now) else { throw OperatorAuthError.sessionExpired }
        return account.member
    }

    public mutating func signOut(_ session: OperatorSession, at now: Date = Date()) {
        guard sessions.removeValue(forKey: session.token) != nil else { return }
        ledger.record(actor: session.member.name, action: "signed out",
                      subject: "operator-\(Self.key(session.member.name))", at: now)
    }

    private static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

// MARK: - Approvals and payouts for signed-in operators

extension StudioPortfolio {
    /// Decides an approval request for a signed-in owner. Apps record decisions
    /// this way; the session must be live and issued by `directory`.
    public mutating func decide(approval id: Int, approve: Bool, session: OperatorSession,
                                in directory: OperatorDirectory, at now: Date = Date()) throws {
        let member = try directory.verify(session, at: now)
        try decide(approval: id, approve: approve, by: member, at: now)
    }

    /// Whether a signed-in operator may take an external action for a project.
    /// A payout (`moveMoney`) also needs a sign-in from the last five minutes
    /// and an approved request that covers payouts.
    public func authorizeExternal(_ permission: StudioPermission, project code: String,
                                  session: OperatorSession, in directory: OperatorDirectory,
                                  at now: Date = Date()) -> AccessDecision {
        let member: StudioMember
        do { member = try directory.verify(session, at: now) } catch {
            return .denied(reason: "\(error)")
        }
        if permission == .moveMoney, now.timeIntervalSince(session.issuedAt) > OperatorDirectory.payoutSignInWindow {
            let minutes = Int(OperatorDirectory.payoutSignInWindow / 60)
            return .denied(reason: OperatorAuthError.signInTooOld(minutes: minutes).description)
        }
        return authorizeExternal(permission, project: code, by: member)
    }
}

// MARK: - Primitives

enum SecureRandom {
    /// Bytes from the system's cryptographic generator (getrandom on Linux,
    /// arc4random on Apple platforms).
    static func bytes(_ count: Int) -> [UInt8] {
        var generator = SystemRandomNumberGenerator()
        return (0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) }
    }

    static func hex(_ count: Int) -> String { bytes(count).map { String(format: "%02x", $0) }.joined() }

    static func constantTimeEqual(_ a: [UInt8], _ b: [UInt8]) -> Bool {
        guard a.count == b.count else { return false }
        var difference: UInt8 = 0
        for i in a.indices { difference |= a[i] ^ b[i] }
        return difference == 0
    }
}

/// HMAC-SHA256 (RFC 2104) over the package's own SHA-256.
enum HMACSHA256 {
    static let blockSize = 64

    static func mac(key: [UInt8], message: [UInt8]) -> [UInt8] { mac(pads(key), message) }

    static func pads(_ key: [UInt8]) -> (inner: [UInt8], outer: [UInt8]) {
        var block = key.count > blockSize ? SHA256.hash(Data(key)) : key
        block += [UInt8](repeating: 0, count: blockSize - block.count)
        return (block.map { $0 ^ 0x36 }, block.map { $0 ^ 0x5c })
    }

    static func mac(_ pads: (inner: [UInt8], outer: [UInt8]), _ message: [UInt8]) -> [UInt8] {
        SHA256.hash(Data(pads.outer + SHA256.hash(Data(pads.inner + message))))
    }
}

/// PBKDF2 with HMAC-SHA256 (RFC 8018).
enum PBKDF2 {
    static func sha256(password: [UInt8], salt: [UInt8], iterations: Int, length: Int) -> [UInt8] {
        precondition(iterations >= 1 && length >= 1)
        let pads = HMACSHA256.pads(password)
        var derived: [UInt8] = []
        var index: UInt32 = 1
        while derived.count < length {
            let counter = [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: index >> UInt32($0)) }
            var u = HMACSHA256.mac(pads, salt + counter)
            var block = u
            var round = 1
            while round < iterations {
                u = HMACSHA256.mac(pads, u)
                for i in block.indices { block[i] ^= u[i] }
                round += 1
            }
            derived += block
            index += 1
        }
        return Array(derived.prefix(length))
    }
}
