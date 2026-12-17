//
//  SocialPublishing.swift
//  Bassam S Faraj Jr CEO
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

// MARK: - Social posting behind the owner's approval
//
// The third Studio launch blocker in BSFJ-STUDIO-P0-AUDIT.md: brand and OH-01
// work could not publish from the studio. Here a post is drafted and checked
// against each platform's limits and the studio's rules on claims and personal
// data, then submitted. Only the signed-in owner approves it, and the approval
// covers that exact post: any change sends it back for approval. An approved
// post goes out through an adapter, once to each account, and the studio never
// sends the same words and media to the same account twice within a day. A
// delivery whose outcome is unknown blocks retries until someone checks the
// platform. Anyone in the studio can hold a post; only the owner can approve it
// again. Captions and evidence stay out of the ledger, which keeps the hash of
// what was approved.

/// Where the studio publishes.
public enum SocialPlatform: String, Codable, CaseIterable, Sendable {
    case instagram, threads, x, facebook, linkedIn
}

/// The limits checked before a post can be submitted. They are the platforms'
/// published limits for standard accounts as of December 2026; check them
/// again whenever a platform changes its rules.
public struct PlatformRules: Equatable, Sendable {
    public let maxCaption: Int
    public let maxHashtags: Int?
    public let needsMedia: Bool
    public let maxVideoSeconds: Double?

    public static func of(_ platform: SocialPlatform) -> PlatformRules {
        switch platform {
        case .instagram: return PlatformRules(maxCaption: 2_200, maxHashtags: 30, needsMedia: true, maxVideoSeconds: nil)
        case .threads: return PlatformRules(maxCaption: 500, maxHashtags: nil, needsMedia: false, maxVideoSeconds: 300)
        case .x: return PlatformRules(maxCaption: 280, maxHashtags: nil, needsMedia: false, maxVideoSeconds: 140)
        case .facebook: return PlatformRules(maxCaption: 63_206, maxHashtags: nil, needsMedia: false, maxVideoSeconds: nil)
        case .linkedIn: return PlatformRules(maxCaption: 3_000, maxHashtags: nil, needsMedia: false, maxVideoSeconds: nil)
        }
    }

    /// A caption's length as the platform counts it, never less. X counts a
    /// link as 23 and most characters outside Latin scripts and punctuation as
    /// two; the other platforms are counted by Unicode scalar, which can only
    /// overcount.
    public static func length(of caption: String, on platform: SocialPlatform) -> Int {
        let text = caption.precomposedStringWithCanonicalMapping
        guard platform == .x else { return text.unicodeScalars.count }
        guard let links = try? NSRegularExpression(pattern: #"(?i)\b(?:https?://)?(?:[a-z0-9-]+\.)+[a-z]{2,}\b(?:/\S*)?"#)
        else { return xWeight(text) }
        let source = text as NSString
        var total = 0
        var cursor = 0
        for match in links.matches(in: text, range: NSRange(location: 0, length: source.length)) {
            total += xWeight(source.substring(with: NSRange(location: cursor, length: match.range.location - cursor)))
            // A link counts 23 however long it is. Without "http" it may not be
            // a link to X, so it counts 23 or its own length, whichever is more.
            let found = source.substring(with: match.range)
            total += found.lowercased().hasPrefix("http") ? 23 : max(23, xWeight(found))
            cursor = match.range.location + match.range.length
        }
        return total + xWeight(source.substring(from: cursor))
    }

    /// The number of hashtags, as Instagram counts them.
    public static func hashtags(in caption: String) -> Int {
        guard let tags = try? NSRegularExpression(pattern: #"(?<![\w#])#[\p{L}\p{N}_]+"#) else { return 0 }
        return tags.numberOfMatches(in: caption, range: NSRange(location: 0, length: (caption as NSString).length))
    }

    private static func xWeight(_ text: String) -> Int {
        text.unicodeScalars.reduce(0) { total, scalar in
            switch scalar.value {
            case 0...4_351, 8_192...8_205, 8_208...8_223, 8_242...8_247: return total + 1
            default: return total + 2
            }
        }
    }
}

/// Claims the studio makes only with evidence: no implied government
/// endorsement, confirmed partners, funding or open vacancies without proof.
public enum ClaimKind: String, Codable, CaseIterable, Sendable {
    case governmentEndorsement
    case partnership
    case funding
    case vacancies
}

public enum ClaimCheck {
    /// The kinds of claim a caption makes, found by the words it uses.
    public static func claims(in caption: String) -> [ClaimKind] {
        ClaimKind.allCases.filter { kind in
            patterns(kind).contains { caption.range(of: $0, options: [.regularExpression, .caseInsensitive]) != nil }
        }
    }

    static func patterns(_ kind: ClaimKind) -> [String] {
        switch kind {
        case .governmentEndorsement:
            return [#"\bendors(?:e|ed|es|ing|ement|ements)\b"#,
                    #"\b(?:state|government|city|county|federal)[- ]backed\b"#,
                    #"\b(?:backed|approved|supported|sanctioned) by the (?:state|government|city|county|governor|mayor)\b"#,
                    #"\bofficial (?:state|government|ohio)\b"#,
                    #"\bstate of ohio\b"#, #"\bgovernor\b"#, #"\bjobsohio\b"#, #"\bohio department\b"#]
        case .partnership:
            return [#"\bpartner(?:s|ed|ing|ship|ships)?\b"#, #"\bsponsor(?:s|ed|ing|ship|ships)?\b"#,
                    #"\bbacked by\b"#, #"\bin collaboration with\b"#, #"\bteam(?:ed|ing)? up with\b"#]
        case .funding:
            return [#"\bfund(?:s|ed|ing|er|ers)?\b"#, #"\bgrants?\b"#, #"\bawarded\b"#,
                    #"\binvest(?:ed|ing|ment|ments|or|ors)\b"#, #"\bpaid (?:positions?|roles?|jobs?|internships?)\b"#]
        case .vacancies:
            return [#"\bhiring\b"#, #"\bjob openings?\b"#, #"\bopen (?:positions?|roles?|jobs?)\b"#,
                    #"\bvacanc(?:y|ies)\b"#, #"\bapply (?:now|today|here)\b"#,
                    #"\b(?:positions?|jobs?|roles?) (?:available|open)\b"#, #"\bjoin our team\b"#]
        }
    }
}

public struct SocialMedia: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case image, video }
    public let kind: Kind
    /// A file in the repository or a hosted address, as the adapter needs it.
    public let reference: String
    /// A video's length, when known.
    public let seconds: Double?

    public init(kind: Kind, reference: String, seconds: Double? = nil) {
        self.kind = kind
        self.reference = reference
        self.seconds = seconds
    }
}

/// One account on one platform. Handles compare without case or a leading "@".
public struct SocialTarget: Codable, Hashable, Sendable, CustomStringConvertible {
    public let platform: SocialPlatform
    public let account: String

    public init(_ platform: SocialPlatform, _ account: String) {
        self.platform = platform
        var handle = account.trimmingCharacters(in: .whitespacesAndNewlines)
        if handle.hasPrefix("@") { handle.removeFirst() }
        self.account = handle
    }

    public var description: String { "\(platform.rawValue) @\(account)" }

    public static func == (a: SocialTarget, b: SocialTarget) -> Bool {
        a.platform == b.platform && a.account.lowercased() == b.account.lowercased()
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(platform)
        hasher.combine(account.lowercased())
    }
}

/// What the owner approves: the words, media, accounts, time and evidence.
public struct PostContent: Codable, Equatable, Sendable {
    public var caption: String
    public var media: [SocialMedia]
    public var targets: [SocialTarget]
    /// When the post should appear; nil means as soon as it is sent.
    public var scheduledFor: Date?
    /// For each kind of claim the caption makes, where the proof is.
    public var evidence: [ClaimKind: String]

    public init(caption: String, media: [SocialMedia] = [], targets: [SocialTarget], scheduledFor: Date? = nil,
                evidence: [ClaimKind: String] = [:]) {
        self.caption = caption
        self.media = media
        self.targets = targets
        self.scheduledFor = scheduledFor
        self.evidence = evidence
    }

    /// The words and media alone: the same ones on one account count as a repeat.
    public var repeatKey: String {
        let words = caption.trimmingCharacters(in: .whitespacesAndNewlines).precomposedStringWithCanonicalMapping
        return SHA256.hex(([words] + media.map { "\($0.kind.rawValue)|\($0.reference)" }).joined(separator: "\u{1F}"))
    }
}

public enum PostReview: String, Codable, Sendable {
    case draft
    case awaitingOwner
    case approved
    case rejected
    /// Stopped by someone in the studio; it needs the owner's approval again.
    case held
}

public enum PublishOutcome: Codable, Equatable, Sendable {
    case published(url: String)
    /// The platform holds it and posts it at that time.
    case scheduled(for: Date)
    /// Given to the owner to post by hand.
    case handedOff
}

public struct PublishReceipt: Codable, Equatable, Sendable {
    public let target: SocialTarget
    public internal(set) var outcome: PublishOutcome
    public let at: Date
    public let repeatKey: String

    /// When the post appears, or appeared, on the account.
    var appearsAt: Date {
        if case .scheduled(let date) = outcome { return date }
        return at
    }
}

public struct SocialPost: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    /// The project the post speaks for, such as BRAND-01.
    public let project: String
    public internal(set) var content: PostContent
    public internal(set) var review: PostReview = .draft
    public internal(set) var approvedBy: StudioMember?
    public internal(set) var approvedAt: Date?
    public internal(set) var approvedHash: String?
    public internal(set) var receipts: [PublishReceipt] = []
    /// Accounts it was sent to whose outcome is not known yet.
    public internal(set) var unsettled: [SocialTarget] = []

    /// Everything the owner approves, in one hash.
    public var contentHash: String {
        let media = content.media.map { "\($0.kind.rawValue)|\($0.reference)|\($0.seconds.map { String($0) } ?? "-")" }
        let targets = content.targets.map { "\($0.platform.rawValue)|\($0.account.lowercased())" }.sorted()
        let time = content.scheduledFor.map { String(format: "%.3f", $0.timeIntervalSince1970) } ?? "on send"
        let evidence = content.evidence.map { "\($0.key.rawValue)=\($0.value)" }.sorted()
        let fields = [project, content.caption.precomposedStringWithCanonicalMapping, time]
            + media + ["targets"] + targets + ["evidence"] + evidence
        return SHA256.hex(fields.joined(separator: "\u{1F}"))
    }

    /// Delivered to every account it names.
    public var isComplete: Bool { content.targets.allSatisfy { target in receipts.contains { $0.target == target } } }
}

/// One approved post for one account. Only the desk issues tickets, so an
/// adapter cannot be handed anything the owner did not approve.
public struct PublishTicket: Equatable, Sendable {
    public let postID: String
    public let project: String
    public let target: SocialTarget
    public let caption: String
    public let media: [SocialMedia]
    public let scheduledFor: Date?
    public let approvedBy: String
    public let releasedBy: String
    public let contentHash: String
}

public enum SocialAdapterError: Error, Equatable, CustomStringConvertible {
    /// The platform certainly did not take the post; it may be sent again.
    case rejected(String)
    /// It may or may not have gone out; someone has to check the platform.
    case unknownOutcome(String)

    public var description: String {
        switch self {
        case .rejected(let reason): return "Not posted: \(reason)"
        case .unknownOutcome(let reason): return "Outcome unknown: \(reason)"
        }
    }
}

/// Delivers tickets to a platform. Adapters that reach a network live with
/// the app that holds the credentials; this framework ships only the hand-off.
public protocol SocialAdapter {
    func supports(_ platform: SocialPlatform) -> Bool
    /// Sends one ticket. Throw `SocialAdapterError.rejected` only when the post
    /// certainly did not go out; any other error counts as an unknown outcome.
    func publish(_ ticket: PublishTicket) async throws -> PublishOutcome
}

/// For accounts the studio cannot post to, such as Instagram Stories or an
/// account that is not connected: the ticket goes to the owner to post by
/// hand, and nothing leaves the studio.
public struct HandOffAdapter: SocialAdapter {
    public init() {}
    public func supports(_ platform: SocialPlatform) -> Bool { true }
    public func publish(_ ticket: PublishTicket) async throws -> PublishOutcome { .handedOff }
}

/// The studio's posts, from draft to delivery, and the tamper-evident history of each.
public struct SocialDesk: Codable, Equatable, Sendable {
    /// The same words and media go to one account at most once in this time.
    public static let repeatWindow: TimeInterval = 24 * 60 * 60
    /// An approval lapses this long after it was given, or after the post's scheduled time if later.
    public static let approvalLifetime: TimeInterval = 24 * 60 * 60

    public private(set) var posts: [SocialPost] = []
    public private(set) var ledger = DecisionLedger()
    /// Addresses the studio publishes on purpose, such as its business inquiries
    /// address. Any other personal data in a caption is refused.
    public let publicContacts: [String]

    public init(publicContacts: [String] = []) {
        self.publicContacts = publicContacts
    }

    public func post(_ id: String) -> SocialPost? { posts.first { $0.id == id } }

    public var awaitingOwner: [SocialPost] { posts.filter { $0.review == .awaitingOwner } }

    /// What stops this content from being submitted. Given `now`, a scheduled
    /// time that has passed counts too.
    public func problems(with content: PostContent, at now: Date? = nil) -> [String] {
        var found: [String] = []
        if content.targets.isEmpty { found.append("Choose at least one account.") }
        if Set(content.targets).count < content.targets.count { found.append("Name each account once.") }
        if content.targets.contains(where: { $0.account.isEmpty }) { found.append("Every account needs a handle.") }
        let caption = content.caption.trimmingCharacters(in: .whitespacesAndNewlines)
        if caption.isEmpty && content.media.isEmpty { found.append("Add a caption or media.") }
        for platform in SocialPlatform.allCases where content.targets.contains(where: { $0.platform == platform }) {
            let rules = PlatformRules.of(platform)
            let length = PlatformRules.length(of: content.caption, on: platform)
            if length > rules.maxCaption {
                found.append("Too long for \(platform.rawValue): \(length) of \(rules.maxCaption) characters.")
            }
            if let most = rules.maxHashtags, PlatformRules.hashtags(in: content.caption) > most {
                found.append("Too many hashtags for \(platform.rawValue): at most \(most).")
            }
            if rules.needsMedia && content.media.isEmpty { found.append("\(platform.rawValue) needs a photo or video.") }
            if let longest = rules.maxVideoSeconds,
               let seconds = content.media.compactMap({ $0.kind == .video ? $0.seconds : nil }).max(), seconds > longest {
                found.append("The video runs \(Int(seconds.rounded(.up))) s; \(platform.rawValue) takes up to \(Int(longest)) s.")
            }
        }
        var screened = content.caption
        for address in publicContacts where !address.isEmpty {
            screened = screened.replacingOccurrences(of: address, with: " ", options: .caseInsensitive)
        }
        let personal = AIGuardrails.redact(screened).counts.filter { $0.value > 0 }.keys
        for kind in PIIKind.allCases where personal.contains(kind) {
            found.append("Remove the \(Self.name(of: kind)) from the caption.")
        }
        for claim in ClaimCheck.claims(in: content.caption)
        where (content.evidence[claim] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            found.append("The caption claims \(Self.name(of: claim)); attach the evidence or change the words.")
        }
        if let now, let time = content.scheduledFor, time < now { found.append("The scheduled time has passed.") }
        return found
    }

    public mutating func draft(id: String, project: String, content: PostContent, by member: StudioMember,
                               at now: Date = Date()) throws {
        try require(member, .prepareDraft, "draft posts")
        guard post(id) == nil else { throw WorkflowError.duplicateItem("post \(id)") }
        let post = SocialPost(id: id, project: project, content: content)
        posts.append(post)
        ledger.record(actor: member.name, action: "post drafted", subject: "post-\(id)",
                      detail: "\(project) for \(Self.list(content.targets)), content \(post.contentHash.prefix(12))", at: now)
    }

    /// Replaces the content. An approved post goes back to draft and needs the
    /// owner again. A post that has been sent anywhere cannot change.
    public mutating func revise(_ id: String, to content: PostContent, by member: StudioMember,
                                at now: Date = Date()) throws {
        try require(member, .prepareDraft, "change posts")
        let i = try index(of: id)
        guard posts[i].receipts.isEmpty && posts[i].unsettled.isEmpty else {
            throw WorkflowError.invalidState("post \(id) has been sent; draft a new post instead")
        }
        posts[i].content = content
        clearApproval(i, to: .draft)
        ledger.record(actor: member.name, action: "post revised", subject: "post-\(id)",
                      detail: "content \(posts[i].contentHash.prefix(12)), back to draft", at: now)
    }

    public mutating func submit(_ id: String, by member: StudioMember, at now: Date = Date()) throws {
        try require(member, .prepareDraft, "submit posts")
        let i = try index(of: id)
        guard posts[i].review == .draft else { throw WorkflowError.invalidState("post \(id) is \(posts[i].review.rawValue), not a draft") }
        let problems = problems(with: posts[i].content, at: now)
        guard problems.isEmpty else { throw WorkflowError.invalidState(problems.joined(separator: " ")) }
        posts[i].review = .awaitingOwner
        ledger.record(actor: member.name, action: "post submitted", subject: "post-\(id)",
                      detail: "content \(posts[i].contentHash.prefix(12)), waiting for the owner", at: now)
    }

    /// The owner approves this exact post, signed in.
    public mutating func approve(_ id: String, session: OperatorSession, in directory: OperatorDirectory,
                                 at now: Date = Date()) throws {
        try approve(id, by: try directory.verify(session, at: now), at: now)
    }

    mutating func approve(_ id: String, by member: StudioMember, at now: Date) throws {
        guard member.role == .owner else { throw WorkflowError.notAuthorized("only the owner approves posts") }
        let i = try index(of: id)
        guard posts[i].review == .awaitingOwner || posts[i].review == .held else {
            throw WorkflowError.invalidState("post \(id) is \(posts[i].review.rawValue), not waiting for approval")
        }
        let problems = problems(with: posts[i].content, at: now)
        guard problems.isEmpty else { throw WorkflowError.invalidState(problems.joined(separator: " ")) }
        posts[i].review = .approved
        posts[i].approvedBy = member
        posts[i].approvedAt = now
        posts[i].approvedHash = posts[i].contentHash
        let time = posts[i].content.scheduledFor.map { "for \(ISO8601DateFormatter().string(from: $0))" } ?? "to send now"
        ledger.record(actor: member.name, action: "post approved", subject: "post-\(id)",
                      detail: "content \(posts[i].contentHash.prefix(12)) \(time)", at: now)
    }

    /// The owner or an executive turns a post down.
    public mutating func reject(_ id: String, by member: StudioMember, note: String = "", at now: Date = Date()) throws {
        try require(member, .decide, "turn posts down")
        let i = try index(of: id)
        guard posts[i].review == .awaitingOwner || posts[i].review == .held else {
            throw WorkflowError.invalidState("post \(id) is \(posts[i].review.rawValue), not waiting for approval")
        }
        clearApproval(i, to: .rejected)
        ledger.record(actor: member.name, action: "post rejected", subject: "post-\(id)",
                      detail: AIGuardrails.sanitize(note), at: now)
    }

    /// Anyone in the studio can stop a post that has not gone out everywhere.
    /// It applies at once, and only the owner can approve it again.
    public mutating func hold(_ id: String, by member: StudioMember, reason: String = "", at now: Date = Date()) throws {
        try require(member, .view, "hold posts")
        let i = try index(of: id)
        guard posts[i].review == .awaitingOwner || posts[i].review == .approved else {
            throw WorkflowError.invalidState("post \(id) is \(posts[i].review.rawValue); nothing to hold")
        }
        clearApproval(i, to: .held)
        ledger.record(actor: member.name, action: "post held", subject: "post-\(id)",
                      detail: AIGuardrails.sanitize(reason), at: now)
    }

    /// Whether the approved post may go to this account now.
    public func mayRelease(_ id: String, to target: SocialTarget, in portfolio: StudioPortfolio,
                           at now: Date = Date()) -> AccessDecision {
        guard let post = post(id) else { return .denied(reason: "no post \(id)") }
        guard post.content.targets.contains(target) else { return .denied(reason: "post \(id) is not for \(target)") }
        guard post.review == .approved, let approver = post.approvedBy, let approvedAt = post.approvedAt,
              post.approvedHash == post.contentHash else {
            return .denied(reason: "post \(id) needs the owner's approval (it is \(post.review.rawValue))")
        }
        let lapses = max(approvedAt, post.content.scheduledFor ?? approvedAt).addingTimeInterval(Self.approvalLifetime)
        guard now <= lapses else { return .denied(reason: "the approval for post \(id) has lapsed; the owner needs to approve it again") }
        let project = portfolio.authorizeExternal(.publishExternally, project: post.project, by: approver)
        guard project.isAllowed else { return project }
        let problems = problems(with: post.content)
        guard problems.isEmpty else { return .denied(reason: problems.joined(separator: " ")) }
        guard !post.receipts.contains(where: { $0.target == target }) else {
            return .denied(reason: "post \(id) has already gone to \(target)")
        }
        guard !post.unsettled.contains(target) else {
            return .denied(reason: "the last send of post \(id) to \(target) has no known outcome; check the platform and settle it first")
        }
        let key = post.content.repeatKey
        let appears = max(now, post.content.scheduledFor ?? now)
        for other in posts where other.id != id {
            if other.content.repeatKey == key && other.unsettled.contains(target) {
                return .denied(reason: "the same post is on its way to \(target) as post \(other.id)")
            }
            for receipt in other.receipts where receipt.target == target && receipt.repeatKey == key
                && abs(receipt.appearsAt.timeIntervalSince(appears)) < Self.repeatWindow {
                return .denied(reason: "the same words and media go to \(target) in post \(other.id); "
                               + "keep them a day apart or change them")
            }
        }
        return .allowed
    }

    /// Issues the ticket for one account and marks the send as under way.
    public mutating func release(_ id: String, to target: SocialTarget, in portfolio: StudioPortfolio,
                                 by member: StudioMember, at now: Date = Date()) throws -> PublishTicket {
        try require(member, .prepareDraft, "send posts")
        if case .denied(let reason) = mayRelease(id, to: target, in: portfolio, at: now) {
            throw WorkflowError.notAuthorized(reason)
        }
        let i = try index(of: id)
        posts[i].unsettled.append(target)
        let post = posts[i]
        ledger.record(actor: member.name, action: "post released", subject: "post-\(id)",
                      detail: "to \(target), content \(post.contentHash.prefix(12))", at: now)
        return PublishTicket(postID: id, project: post.project, target: target, caption: post.content.caption,
                             media: post.content.media, scheduledFor: post.content.scheduledFor,
                             approvedBy: post.approvedBy?.name ?? "", releasedBy: member.name,
                             contentHash: post.contentHash)
    }

    /// Records what the platform did with a ticket.
    @discardableResult
    public mutating func record(_ ticket: PublishTicket, outcome: PublishOutcome, at now: Date = Date()) throws -> PublishReceipt {
        let i = try sentIndex(ticket)
        posts[i].unsettled.removeAll { $0 == ticket.target }
        let receipt = PublishReceipt(target: ticket.target, outcome: outcome, at: now, repeatKey: posts[i].content.repeatKey)
        posts[i].receipts.append(receipt)
        ledger.record(actor: ticket.releasedBy, action: "post delivered", subject: "post-\(ticket.postID)",
                      detail: "\(ticket.target): \(Self.text(of: outcome))", at: now)
        return receipt
    }

    /// Records a failed send. A rejection frees the account for another try;
    /// an unknown outcome keeps it blocked until `settle`.
    public mutating func recordFailure(_ ticket: PublishTicket, _ error: SocialAdapterError, at now: Date = Date()) throws {
        let i = try sentIndex(ticket)
        if case .rejected = error { posts[i].unsettled.removeAll { $0 == ticket.target } }
        let action: String
        switch error {
        case .rejected: action = "post refused by platform"
        case .unknownOutcome: action = "post outcome unknown"
        }
        ledger.record(actor: ticket.releasedBy, action: action, subject: "post-\(ticket.postID)",
                      detail: AIGuardrails.sanitize("\(ticket.target): \(error)"), at: now)
    }

    /// After checking the platform, the owner or an executive records whether
    /// a send with an unknown outcome went out: its address if it did, nil if not.
    public mutating func settle(_ id: String, target: SocialTarget, liveAt url: String?, by member: StudioMember,
                                at now: Date = Date()) throws {
        try require(member, .decide, "settle sends")
        let i = try index(of: id)
        guard posts[i].unsettled.contains(target) else {
            throw WorkflowError.invalidState("post \(id) has no unsettled send to \(target)")
        }
        posts[i].unsettled.removeAll { $0 == target }
        if let url {
            posts[i].receipts.append(PublishReceipt(target: target, outcome: .published(url: url), at: now,
                                                    repeatKey: posts[i].content.repeatKey))
        }
        ledger.record(actor: member.name, action: "post settled", subject: "post-\(id)",
                      detail: "\(target): " + (url.map { "live at \($0)" } ?? "not posted"), at: now)
    }

    /// Records the address of a post that was scheduled or handed off once it is live.
    public mutating func markLive(_ id: String, target: SocialTarget, url: String, by member: StudioMember,
                                  at now: Date = Date()) throws {
        try require(member, .prepareDraft, "record live posts")
        let i = try index(of: id)
        guard let r = posts[i].receipts.firstIndex(where: { $0.target == target }) else {
            throw WorkflowError.invalidState("post \(id) has not gone to \(target)")
        }
        posts[i].receipts[r].outcome = .published(url: url)
        ledger.record(actor: member.name, action: "post live", subject: "post-\(id)",
                      detail: "\(target): \(url)", at: now)
    }

    /// Releases one account's ticket, sends it through the adapter and records the outcome.
    public mutating func publish(_ id: String, to target: SocialTarget, through adapter: some SocialAdapter,
                                 in portfolio: StudioPortfolio, by member: StudioMember,
                                 at now: Date = Date()) async throws -> PublishReceipt {
        guard adapter.supports(target.platform) else {
            throw WorkflowError.invalidState("this adapter does not post to \(target.platform.rawValue)")
        }
        let ticket = try release(id, to: target, in: portfolio, by: member, at: now)
        do {
            let outcome = try await adapter.publish(ticket)
            return try record(ticket, outcome: outcome, at: now)
        } catch let error as SocialAdapterError {
            try recordFailure(ticket, error, at: now)
            throw error
        } catch {
            try recordFailure(ticket, .unknownOutcome("\(error)"), at: now)
            throw error
        }
    }

    // MARK: Helpers

    private func require(_ member: StudioMember, _ permission: StudioPermission, _ what: String) throws {
        guard StudioAccessPolicy.check(member, permission).isAllowed else {
            throw WorkflowError.notAuthorized("\(member.name) (\(member.role.rawValue)) cannot \(what)")
        }
    }

    private mutating func clearApproval(_ i: Int, to review: PostReview) {
        posts[i].review = review
        posts[i].approvedBy = nil
        posts[i].approvedAt = nil
        posts[i].approvedHash = nil
    }

    private func index(of id: String) throws -> Int {
        guard let i = posts.firstIndex(where: { $0.id == id }) else { throw WorkflowError.unknownItem("post \(id)") }
        return i
    }

    private func sentIndex(_ ticket: PublishTicket) throws -> Int {
        let i = try index(of: ticket.postID)
        guard posts[i].unsettled.contains(ticket.target), posts[i].contentHash == ticket.contentHash else {
            throw WorkflowError.invalidState("post \(ticket.postID) has no send under way to \(ticket.target)")
        }
        return i
    }

    private static func list(_ targets: [SocialTarget]) -> String {
        targets.isEmpty ? "no accounts" : targets.map(\.description).joined(separator: ", ")
    }

    private static func text(of outcome: PublishOutcome) -> String {
        switch outcome {
        case .published(let url): return "live at \(url)"
        case .scheduled(let date): return "scheduled for \(ISO8601DateFormatter().string(from: date))"
        case .handedOff: return "handed to the owner to post by hand"
        }
    }

    private static func name(of kind: PIIKind) -> String {
        switch kind {
        case .email: return "email address"
        case .phone: return "phone number"
        case .socialSecurityNumber: return "Social Security number"
        case .paymentCard: return "card number"
        }
    }

    private static func name(of claim: ClaimKind) -> String {
        switch claim {
        case .governmentEndorsement: return "government backing"
        case .partnership: return "partners or sponsors"
        case .funding: return "funding"
        case .vacancies: return "open positions"
        }
    }
}
