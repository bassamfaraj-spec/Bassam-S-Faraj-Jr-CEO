//
//  ContactConsent.swift
//  Bassam S Faraj Jr CEO
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

// MARK: - Consented contacts
//
// The second Studio launch blocker in BSFJ-STUDIO-P0-AUDIT.md: there was no
// approved recipient model for one-to-one outreach. Here every contact carries
// the consents they gave (what for, on which channel, where and when they
// agreed, and the evidence), waits for an owner or executive review, and can
// withdraw at any moment. `mayContact` is the one check a message goes
// through: it allows only a reviewed contact with a live consent for that
// purpose on that channel. Addresses never go into the ledger.

/// Why a contact agreed to hear from the studio.
public enum ConsentPurpose: String, Codable, CaseIterable, Sendable {
    /// One-to-one collaboration invitations (BRAND-01).
    case collaboration
    /// Follow-up on an expression of interest (OH-01).
    case talentInterest
    /// Updates about The Network Beyond and its launch.
    case launchUpdates
}

/// Where the studio may reach a contact.
public enum ContactChannel: String, Codable, CaseIterable, Sendable {
    case email, instagram, threads, x, linkedIn, facebook, phone
}

/// One consent: what the contact agreed to, where, when, and the proof.
public struct ConsentRecord: Codable, Equatable, Sendable {
    public let purpose: ConsentPurpose
    public let channel: ContactChannel
    public let grantedAt: Date
    /// Where the contact agreed, such as "OH-01 interest form v1".
    public let source: String
    /// What proves it, such as a form submission ID or a message reference.
    public let evidence: String
    public let expiresAt: Date?
    public internal(set) var withdrawnAt: Date?

    public init(purpose: ConsentPurpose, channel: ContactChannel, grantedAt: Date,
                source: String, evidence: String, expiresAt: Date? = nil) {
        self.purpose = purpose
        self.channel = channel
        self.grantedAt = grantedAt
        self.source = source
        self.evidence = evidence
        self.expiresAt = expiresAt
    }

    /// Granted, not yet withdrawn and not expired at `now`.
    public func isLive(at now: Date) -> Bool {
        guard grantedAt <= now else { return false }
        if let withdrawnAt, withdrawnAt <= now { return false }
        if let expiresAt, expiresAt <= now { return false }
        return true
    }
}

public enum ContactReview: String, Codable, Sendable {
    case pending
    case approved
    case rejected
}

public struct StudioContact: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    /// The project the contact belongs to, such as BRAND-01 or OH-01.
    public let project: String
    /// The address or handle on each channel. Never written to the ledger.
    public let addresses: [ContactChannel: String]
    public internal(set) var consents: [ConsentRecord]
    public internal(set) var review: ContactReview = .pending
    public internal(set) var reviewedBy: String?
}

/// The studio's contacts and the tamper-evident history of every change.
public struct ContactBook: Codable, Equatable, Sendable {
    public private(set) var contacts: [StudioContact] = []
    public private(set) var ledger = DecisionLedger()

    public init() {}

    public var awaitingReview: [StudioContact] { contacts.filter { $0.review == .pending } }

    /// Adds a contact who gave at least one consent, each with its source and
    /// evidence and an address on its channel. New contacts wait for review.
    public mutating func add(id: String, name: String, project: String,
                             addresses: [ContactChannel: String], consents: [ConsentRecord],
                             by member: StudioMember, at now: Date = Date()) throws {
        guard StudioAccessPolicy.check(member, .prepareDraft).isAllowed else {
            throw WorkflowError.notAuthorized("\(member.name) cannot add contacts")
        }
        guard !contacts.contains(where: { $0.id == id }) else { throw WorkflowError.duplicateItem("contact \(id)") }
        guard !consents.isEmpty else { throw WorkflowError.invalidState("contact \(id) has no recorded consent") }
        for consent in consents {
            guard !consent.source.trimmingCharacters(in: .whitespaces).isEmpty,
                  !consent.evidence.trimmingCharacters(in: .whitespaces).isEmpty else {
                throw WorkflowError.invalidState("every consent for contact \(id) needs a source and evidence")
            }
            guard addresses[consent.channel] != nil else {
                throw WorkflowError.invalidState("contact \(id) agreed on \(consent.channel.rawValue) but has no address there")
            }
        }
        contacts.append(StudioContact(id: id, name: name, project: project, addresses: addresses, consents: consents))
        ledger.record(actor: member.name, action: "contact added", subject: "contact-\(id)",
                      detail: "\(project): \(consents.count) consent(s), awaiting review", at: now)
    }

    /// The owner or an executive approves or rejects a contact for outreach.
    public mutating func review(_ id: String, approve: Bool, by member: StudioMember,
                                note: String = "", at now: Date = Date()) throws {
        guard StudioAccessPolicy.check(member, .decide).isAllowed else {
            throw WorkflowError.notAuthorized("only the owner or an executive reviews contacts")
        }
        let i = try index(of: id)
        guard contacts[i].review == .pending else { throw WorkflowError.invalidState("contact \(id) is already reviewed") }
        contacts[i].review = approve ? .approved : .rejected
        contacts[i].reviewedBy = member.name
        ledger.record(actor: member.name, action: approve ? "contact approved" : "contact rejected",
                      subject: "contact-\(id)", detail: AIGuardrails.sanitize(note), at: now)
    }

    /// Records a withdrawal for one purpose, one channel, or everything. Anyone
    /// in the studio may record it and it applies at once: a withdrawal never
    /// waits for review.
    public mutating func withdraw(_ id: String, purpose: ConsentPurpose? = nil, channel: ContactChannel? = nil,
                                  by member: StudioMember, at now: Date = Date()) throws {
        guard StudioAccessPolicy.check(member, .view).isAllowed else {
            throw WorkflowError.notAuthorized("\(member.name) cannot update contacts")
        }
        let i = try index(of: id)
        var count = 0
        for j in contacts[i].consents.indices where contacts[i].consents[j].withdrawnAt == nil
            && (purpose == nil || contacts[i].consents[j].purpose == purpose)
            && (channel == nil || contacts[i].consents[j].channel == channel) {
            contacts[i].consents[j].withdrawnAt = now
            count += 1
        }
        ledger.record(actor: member.name, action: "consent withdrawn", subject: "contact-\(id)",
                      detail: "\(count) consent(s): \(purpose?.rawValue ?? "every purpose") on \(channel?.rawValue ?? "every channel")",
                      at: now)
    }

    /// Deletes a contact and everything held about them, on request or when
    /// their data's retention period ends. The ledger keeps only that it happened.
    public mutating func erase(_ id: String, by member: StudioMember, at now: Date = Date()) throws {
        guard StudioAccessPolicy.check(member, .prepareDraft).isAllowed else {
            throw WorkflowError.notAuthorized("\(member.name) cannot delete contacts")
        }
        contacts.remove(at: try index(of: id))
        ledger.record(actor: member.name, action: "contact erased", subject: "contact-\(id)", at: now)
    }

    /// The check before any one-to-one message: the contact is approved and
    /// holds a live consent for this purpose on this channel.
    public func mayContact(_ id: String, for purpose: ConsentPurpose, on channel: ContactChannel,
                           at now: Date = Date()) -> AccessDecision {
        guard let contact = contacts.first(where: { $0.id == id }) else { return .denied(reason: "no contact \(id)") }
        switch contact.review {
        case .pending: return .denied(reason: "contact \(id) is awaiting review")
        case .rejected: return .denied(reason: "contact \(id) was not approved for outreach")
        case .approved: break
        }
        guard contact.consents.contains(where: { $0.purpose == purpose && $0.channel == channel && $0.isLive(at: now) }) else {
            return .denied(reason: "contact \(id) has no live consent for \(purpose.rawValue) on \(channel.rawValue)")
        }
        return .allowed
    }

    private func index(of id: String) throws -> Int {
        guard let i = contacts.firstIndex(where: { $0.id == id }) else { throw WorkflowError.unknownItem("contact \(id)") }
        return i
    }
}

extension StudioPortfolio {
    /// Whether `member` may send one message to a contact: the contact's
    /// project needs an owner approval that covers outreach, and the contact a
    /// live consent for this purpose on this channel.
    public func authorizeOutreach(to id: String, in book: ContactBook, for purpose: ConsentPurpose,
                                  on channel: ContactChannel, by member: StudioMember,
                                  at now: Date = Date()) -> AccessDecision {
        guard let contact = book.contacts.first(where: { $0.id == id }) else { return .denied(reason: "no contact \(id)") }
        let project = authorizeExternal(.publishExternally, project: contact.project, by: member)
        guard project.isAllowed else { return project }
        return book.mayContact(id, for: purpose, on: channel, at: now)
    }
}
