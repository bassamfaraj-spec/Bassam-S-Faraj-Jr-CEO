//
//  InterestForm.swift
//  Bassam S Faraj Jr CEO
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

// MARK: - The OH-01 expression-of-interest form
//
// The fourth Studio launch blocker in BSFJ-STUDIO-P0-AUDIT.md: an intake form
// for OH-01 with a privacy notice and consent logging. The form stays closed
// until counsel's review of that exact notice is recorded and the signed-in
// owner opens it, and OH-01 must hold the owner's approval for its public
// launch (#9). It takes only what the notice lists, from adults who tick the
// agreement themselves, and the optional note loses any phone, ID or card
// number. Each submission becomes a contact whose consents cite the submission
// and the notice version and expire with the retention period, so follow-up
// passes the same review and `authorizeOutreach` checks as any other outreach.
// Withdrawals apply at once. Deleted and expired submissions leave a ledger
// line without personal data.
//
// A saved form holds names and email addresses: keep it out of the public
// repository and off the dashboard. Share only `summary`, which holds counts.

/// What brings someone to the form.
public enum InterestKind: String, Codable, CaseIterable, Sendable {
    /// They might want to work in the initiative's fields one day.
    case talent
    /// An employer.
    case employer
    /// An organization that might want to work with the initiative.
    case partner
    /// They want to follow or support it.
    case community
}

/// Where someone is, at the coarsest useful level.
public enum InterestRegion: String, Codable, CaseIterable, Sendable {
    case centralOhio, elsewhereInOhio, outsideOhio
}

/// The notice people read before they agree. Counsel's review covers one exact version.
public struct PrivacyNotice: Codable, Equatable, Sendable {
    public let version: String
    public let text: String
    /// Submissions are deleted this many days after they arrive.
    public let retentionDays: Int

    public init(version: String, text: String, retentionDays: Int) {
        self.version = version
        self.text = text
        self.retentionDays = retentionDays
    }

    /// The fingerprint of this version: any change to it needs a new review.
    public var hash: String { SHA256.hex([version, text, String(retentionDays)].joined(separator: "\u{1F}")) }

    /// Blanks still to fill in, written in braces, such as "{contact address}".
    public var placeholders: [String] {
        guard let blanks = try? NSRegularExpression(pattern: #"\{[^{}\n]+\}"#) else { return [] }
        let source = text as NSString
        return blanks.matches(in: text, range: NSRange(location: 0, length: source.length))
            .map { source.substring(with: $0.range) }
    }
}

/// The owner's record that counsel reviewed one version of the notice.
public struct CounselReview: Codable, Equatable, Sendable {
    public let reviewer: String
    /// Where the review is, such as the memo's date or file name.
    public let reference: String
    public let noticeVersion: String
    public let noticeHash: String
    public let recordedBy: String
    public let at: Date
}

public enum InterestFormState: String, Codable, Sendable {
    case draft, open, closed
}

/// What a person filled in. The boxes start unticked.
public struct InterestAnswers: Equatable, Sendable {
    public var kind: InterestKind
    public var name: String
    public var email: String
    public var region: InterestRegion?
    public var roleFamilies: [String]
    public var note: String
    /// "I am 18 or older."
    public var isAdult: Bool
    /// The required agreement to keep the answers and email about this interest.
    public var agreesToFollowUp: Bool
    /// The optional agreement to occasional updates.
    public var wantsUpdates: Bool

    public init(kind: InterestKind, name: String, email: String, region: InterestRegion? = nil,
                roleFamilies: [String] = [], note: String = "", isAdult: Bool = false,
                agreesToFollowUp: Bool = false, wantsUpdates: Bool = false) {
        self.kind = kind
        self.name = name
        self.email = email
        self.region = region
        self.roleFamilies = roleFamilies
        self.note = note
        self.isAdult = isAdult
        self.agreesToFollowUp = agreesToFollowUp
        self.wantsUpdates = wantsUpdates
    }
}

public struct InterestSubmission: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let receivedAt: Date
    public let noticeVersion: String
    public let kind: InterestKind
    public let name: String
    public let email: String
    public let region: InterestRegion?
    public let roleFamilies: [String]
    /// The note as kept, with phone, ID and card numbers removed.
    public let note: String
    public let wantsUpdates: Bool
}

/// What the person sees after sending the form.
public struct InterestReceipt: Equatable, Sendable {
    public let reference: String
    public let receivedAt: Date
    public let noticeVersion: String
    public let agreedTo: [ConsentPurpose]
}

public enum InterestFormError: Error, Equatable, CustomStringConvertible {
    case closed
    case needsAdult
    case needsAgreement
    case invalid(String)

    public var description: String {
        switch self {
        case .closed: return "This form isn't open."
        case .needsAdult: return "This form is for people 18 or older."
        case .needsAgreement: return "Please tick the agreement so we can keep your answers and write to you about them."
        case .invalid(let message): return message
        }
    }
}

/// Counts only: safe for the dashboard.
public struct InterestSummary: Codable, Equatable, Sendable {
    public let state: InterestFormState
    public let noticeVersion: String
    public let counselReviewed: Bool
    public let held: Int
    public let awaitingReview: Int
    public let approved: Int
    public let withdrawn: Int
    public let erased: Int
}

public struct InterestForm: Codable, Equatable, Sendable {
    public static let project = "OH-01"
    public static let nameLimit = 100
    public static let noteLimit = 500
    /// Who adds contacts when a form arrives: the form itself, with an assistant's permissions.
    static let intake = StudioMember(name: "OH-01 interest form", role: .assistant)

    public private(set) var notice: PrivacyNotice
    public private(set) var counselReview: CounselReview?
    /// The kinds of work people may pick, set by task O1.2. Empty until then.
    public private(set) var roleFamilies: [String]
    public private(set) var state: InterestFormState = .draft
    public private(set) var submissions: [InterestSubmission] = []
    /// Contacts, consents, reviews and withdrawals for every submission.
    public private(set) var book = ContactBook()
    public private(set) var ledger = DecisionLedger()
    public private(set) var erasedCount = 0
    private var nextNumber = 1

    public init(notice: PrivacyNotice, roleFamilies: [String] = []) {
        self.notice = notice
        self.roleFamilies = roleFamilies
    }

    /// What still keeps the form from opening.
    public func openingProblems(in portfolio: StudioPortfolio) -> [String] {
        var found: [String] = []
        for blank in notice.placeholders { found.append("Fill in \(blank) in the notice.") }
        if notice.retentionDays < 1 { found.append("Set how many days submissions are kept.") }
        if counselReview?.noticeHash != notice.hash {
            found.append("Record counsel's review of notice \(notice.version).")
        }
        let owner = StudioMember(name: ExecutiveWorkflowCore.owner, role: .owner)
        if !portfolio.authorizeExternal(.publishExternally, project: Self.project, by: owner).isAllowed {
            found.append("\(Self.project) needs the owner's approval for its public launch.")
        }
        return found
    }

    /// Replaces the notice or the list of role families. A new notice needs a
    /// new review, and an open form closes until the owner opens it again.
    public mutating func revise(notice: PrivacyNotice? = nil, roleFamilies: [String]? = nil,
                                by member: StudioMember, at now: Date = Date()) throws {
        try require(member, .prepareDraft, "change the form")
        if let notice, notice != self.notice {
            self.notice = notice
            counselReview = nil
            if state == .open { state = .closed }
            ledger.record(actor: member.name, action: "notice revised", subject: "form-\(Self.project)",
                          detail: "notice \(notice.version) (\(notice.hash.prefix(12))), needs counsel's review", at: now)
        }
        if let roleFamilies, roleFamilies != self.roleFamilies {
            self.roleFamilies = roleFamilies
            ledger.record(actor: member.name, action: "role families revised", subject: "form-\(Self.project)",
                          detail: "\(roleFamilies.count) role families", at: now)
        }
    }

    /// The signed-in owner records that counsel reviewed this exact notice.
    public mutating func recordCounselReview(reviewer: String, reference: String, session: OperatorSession,
                                             in directory: OperatorDirectory, at now: Date = Date()) throws {
        try recordCounselReview(reviewer: reviewer, reference: reference, by: try directory.verify(session, at: now), at: now)
    }

    mutating func recordCounselReview(reviewer: String, reference: String, by member: StudioMember, at now: Date) throws {
        guard member.role == .owner else { throw WorkflowError.notAuthorized("only the owner records counsel's review") }
        guard notice.placeholders.isEmpty else {
            throw WorkflowError.invalidState("fill in the notice's blanks before counsel's review is recorded")
        }
        let who = reviewer.trimmingCharacters(in: .whitespacesAndNewlines)
        let ref = reference.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !who.isEmpty, !ref.isEmpty else {
            throw WorkflowError.invalidState("name the reviewer and where their review is")
        }
        counselReview = CounselReview(reviewer: who, reference: ref, noticeVersion: notice.version,
                                      noticeHash: notice.hash, recordedBy: member.name, at: now)
        ledger.record(actor: member.name, action: "counsel review recorded", subject: "form-\(Self.project)",
                      detail: "notice \(notice.version) (\(notice.hash.prefix(12))) reviewed by \(who), \(ref)", at: now)
    }

    /// The signed-in owner opens the form once nothing stands in the way.
    public mutating func open(session: OperatorSession, in directory: OperatorDirectory, portfolio: StudioPortfolio,
                              at now: Date = Date()) throws {
        try open(by: try directory.verify(session, at: now), portfolio: portfolio, at: now)
    }

    mutating func open(by member: StudioMember, portfolio: StudioPortfolio, at now: Date) throws {
        guard member.role == .owner else { throw WorkflowError.notAuthorized("only the owner opens the form") }
        guard state != .open else { return }
        let problems = openingProblems(in: portfolio)
        guard problems.isEmpty else { throw WorkflowError.invalidState(problems.joined(separator: " ")) }
        state = .open
        ledger.record(actor: member.name, action: "form opened", subject: "form-\(Self.project)",
                      detail: "notice \(notice.version)", at: now)
    }

    /// Anyone in the studio can close the form, at once.
    public mutating func close(by member: StudioMember, reason: String = "", at now: Date = Date()) throws {
        try require(member, .view, "close the form")
        guard state == .open else { return }
        state = .closed
        ledger.record(actor: member.name, action: "form closed", subject: "form-\(Self.project)",
                      detail: AIGuardrails.sanitize(reason), at: now)
    }

    /// Takes one filled-in form. Sending the same address twice gives two
    /// references, so the answer never reveals who is already on file.
    @discardableResult
    public mutating func submit(_ answers: InterestAnswers, at now: Date = Date()) throws -> InterestReceipt {
        guard state == .open else { throw InterestFormError.closed }
        guard answers.isAdult else { throw InterestFormError.needsAdult }
        guard answers.agreesToFollowUp else { throw InterestFormError.needsAgreement }
        let name = answers.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= Self.nameLimit else {
            throw InterestFormError.invalid("Please enter your name, up to \(Self.nameLimit) characters.")
        }
        let email = answers.email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard email.count <= 254,
              email.range(of: #"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil else {
            throw InterestFormError.invalid("Please enter a valid email address.")
        }
        guard answers.roleFamilies.allSatisfy({ roleFamilies.contains($0) }) else {
            throw InterestFormError.invalid("Please choose kinds of work from the list.")
        }
        let note = answers.note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard note.count <= Self.noteLimit else {
            throw InterestFormError.invalid("Please keep the note to \(Self.noteLimit) characters.")
        }

        let id = String(format: "EOI-%04d", nextNumber)
        let expires = now.addingTimeInterval(TimeInterval(notice.retentionDays) * 86_400)
        let source = "\(Self.project) interest form, notice \(notice.version)"
        var purposes: [ConsentPurpose] = [.talentInterest]
        if answers.wantsUpdates { purposes.append(.launchUpdates) }
        let consents = purposes.map {
            ConsentRecord(purpose: $0, channel: .email, grantedAt: now, source: source,
                          evidence: "submission \(id)", expiresAt: expires)
        }
        try book.add(id: id, name: name, project: Self.project, addresses: [.email: email],
                     consents: consents, by: Self.intake, at: now)
        nextNumber += 1
        submissions.append(InterestSubmission(
            id: id, receivedAt: now, noticeVersion: notice.version, kind: answers.kind, name: name, email: email,
            region: answers.region, roleFamilies: answers.roleFamilies, note: AIGuardrails.sanitize(note),
            wantsUpdates: answers.wantsUpdates))
        ledger.record(actor: Self.intake.name, action: "interest received", subject: "submission-\(id)",
                      detail: "\(answers.kind.rawValue), \(answers.region?.rawValue ?? "no region"), "
                          + "notice \(notice.version), \(consents.count) consent(s)", at: now)
        return InterestReceipt(reference: id, receivedAt: now, noticeVersion: notice.version, agreedTo: purposes)
    }

    /// The owner or an executive approves or rejects a submission for follow-up.
    public mutating func review(_ id: String, approve: Bool, by member: StudioMember, note: String = "",
                                at now: Date = Date()) throws {
        try book.review(id, approve: approve, by: member, note: note, at: now)
    }

    /// Records a withdrawal for every submission from this address. It applies
    /// at once, whoever records it. Returns how many submissions it covered.
    @discardableResult
    public mutating func withdraw(email: String, by member: StudioMember, at now: Date = Date()) throws -> Int {
        try require(member, .view, "record withdrawals")
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let ids = submissions.filter { $0.email.lowercased() == address }.map(\.id)
        for id in ids { try book.withdraw(id, by: member, at: now) }
        ledger.record(actor: member.name, action: "withdrawal recorded", subject: "form-\(Self.project)",
                      detail: "\(ids.count) submission(s)", at: now)
        return ids.count
    }

    /// Deletes a submission and its contact, on request or at the end of its retention period.
    public mutating func erase(_ id: String, by member: StudioMember, reason: String, at now: Date = Date()) throws {
        try require(member, .prepareDraft, "delete submissions")
        guard let i = submissions.firstIndex(where: { $0.id == id }) else {
            throw WorkflowError.unknownItem("submission \(id)")
        }
        try book.erase(id, by: member, at: now)
        submissions.remove(at: i)
        erasedCount += 1
        ledger.record(actor: member.name, action: "submission erased", subject: "submission-\(id)",
                      detail: AIGuardrails.sanitize(reason), at: now)
    }

    /// Submissions whose retention period has ended.
    public func expired(at now: Date = Date()) -> [String] {
        let keep = TimeInterval(notice.retentionDays) * 86_400
        return submissions.filter { $0.receivedAt.addingTimeInterval(keep) <= now }.map(\.id)
    }

    /// Deletes every submission whose retention period has ended.
    @discardableResult
    public mutating func eraseExpired(by member: StudioMember, at now: Date = Date()) throws -> [String] {
        let due = expired(at: now)
        for id in due { try erase(id, by: member, reason: "retention period ended", at: now) }
        return due
    }

    public func summary(at now: Date = Date()) -> InterestSummary {
        InterestSummary(
            state: state, noticeVersion: notice.version, counselReviewed: counselReview?.noticeHash == notice.hash,
            held: submissions.count, awaitingReview: book.awaitingReview.count,
            approved: book.contacts.filter { $0.review == .approved }.count,
            withdrawn: book.contacts.filter { contact in contact.consents.allSatisfy { $0.withdrawnAt != nil } }.count,
            erased: erasedCount)
    }

    private func require(_ member: StudioMember, _ permission: StudioPermission, _ what: String) throws {
        guard StudioAccessPolicy.check(member, permission).isAllowed else {
            throw WorkflowError.notAuthorized("\(member.name) (\(member.role.rawValue)) cannot \(what)")
        }
    }
}
