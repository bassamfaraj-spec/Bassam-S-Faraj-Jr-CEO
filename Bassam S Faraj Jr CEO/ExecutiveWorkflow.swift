//
//  ExecutiveWorkflow.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  The CEO daily workflow (Storyboard 1): open the morning review, see the
//  three most important actions, delegate, decide, and have every step
//  recorded with a timestamp and an accountable actor.
//

import Foundation

public enum ActionPriority: Int, Codable, Comparable, CaseIterable, Sendable {
    case low = 1, medium = 2, high = 3, critical = 4

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

public enum ActionStatus: String, Codable, Sendable {
    case open
    case delegated
    case awaitingDecision
    case done
    case declined

    public var isActive: Bool { self != .done && self != .declined }
}

public struct ActionItem: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public var title: String
    public var owner: String
    public var deadline: Date
    public var nextStep: String
    public var priority: ActionPriority
    public var status: ActionStatus

    public init(id: String, title: String, owner: String, deadline: Date, nextStep: String,
                priority: ActionPriority, status: ActionStatus = .open) {
        self.id = id
        self.title = title
        self.owner = owner
        self.deadline = deadline
        self.nextStep = nextStep
        self.priority = priority
        self.status = status
    }

    public func isOverdue(at now: Date) -> Bool { status.isActive && deadline < now }
}

public struct StudioNotification: Codable, Equatable, Sendable {
    public let recipient: String
    public let message: String
    public let sentAt: Date
}

public enum WorkflowError: Error, Equatable, CustomStringConvertible {
    case notAuthorized(String)
    case unknownMember(String)
    case unknownItem(String)
    case duplicateItem(String)
    case invalidState(String)

    public var description: String {
        switch self {
        case .notAuthorized(let reason): return "Not authorized: \(reason)"
        case .unknownMember(let name): return "No studio member named \(name)"
        case .unknownItem(let id): return "No action item \(id)"
        case .duplicateItem(let id): return "Action item \(id) already exists"
        case .invalidState(let reason): return "Invalid state: \(reason)"
        }
    }
}

/// What the person sees when they open the morning review.
public struct DailyBriefing: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case ready
        /// Nothing is waiting; the message says so instead of a blank screen.
        case empty(message: String)
    }

    public let state: State
    public let topActions: [ActionItem]
    public let overdueCount: Int
    public let awaitingDecision: [ActionItem]
}

public struct ExecutiveWorkspace: Codable, Equatable, Sendable {
    public private(set) var members: [StudioMember]
    public private(set) var items: [ActionItem] = []
    public private(set) var ledger = DecisionLedger()
    public private(set) var notifications: [StudioNotification] = []
    /// True while there are changes that have not been saved successfully.
    public private(set) var hasUnsavedChanges = false

    public init(members: [StudioMember]) {
        self.members = members
    }

    // MARK: Members

    public func member(named name: String) throws -> StudioMember {
        guard let member = members.first(where: { $0.name == name }) else { throw WorkflowError.unknownMember(name) }
        return member
    }

    private func require(_ actor: String, _ permission: StudioPermission) throws -> StudioMember {
        let member = try member(named: actor)
        if case .denied(let reason) = StudioAccessPolicy.check(member, permission) {
            throw WorkflowError.notAuthorized(reason)
        }
        return member
    }

    private func index(of id: String) throws -> Int {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw WorkflowError.unknownItem(id) }
        return index
    }

    private mutating func notify(_ recipient: String, _ message: String, at now: Date) {
        notifications.append(StudioNotification(recipient: recipient, message: AIGuardrails.sanitize(message), sentAt: now))
    }

    // MARK: Morning review

    /// Active actions, highest priority first, then the earliest deadline.
    private var ranked: [ActionItem] {
        items.filter { $0.status.isActive }.sorted {
            if $0.priority != $1.priority { return $0.priority > $1.priority }
            if $0.deadline != $1.deadline { return $0.deadline < $1.deadline }
            return $0.id < $1.id
        }
    }

    /// The three most important active actions: highest priority first, then
    /// the earliest deadline. Overdue items are reported separately.
    public func briefing(at now: Date = Date(), limit: Int = 3) -> DailyBriefing {
        let ranked = self.ranked
        let state: DailyBriefing.State = ranked.isEmpty
            ? .empty(message: "Nothing is waiting on you. Add an action or check back after your team reports in.")
            : .ready
        return DailyBriefing(state: state,
                             topActions: Array(ranked.prefix(limit)),
                             overdueCount: ranked.filter { $0.isOverdue(at: now) }.count,
                             awaitingDecision: ranked.filter { $0.status == .awaitingDecision })
    }

    /// Every active action due within `window` of `now`, overdue ones included,
    /// in briefing order: the dashboard's "Due within two days" list.
    public func dueSoon(at now: Date = Date(), within window: TimeInterval = 2 * 86_400) -> [ActionItem] {
        ranked.filter { $0.deadline <= now.addingTimeInterval(window) }
    }

    // MARK: Changes

    public mutating func add(_ item: ActionItem, by actor: String, at now: Date = Date()) throws {
        _ = try require(actor, .prepareDraft)
        guard !items.contains(where: { $0.id == item.id }) else { throw WorkflowError.duplicateItem(item.id) }
        _ = try member(named: item.owner)
        items.append(item)
        ledger.record(actor: actor, action: "created", subject: item.id, detail: item.title, at: now)
        hasUnsavedChanges = true
    }

    public mutating func delegate(_ id: String, to assignee: String, by actor: String,
                                  note: String = "", at now: Date = Date()) throws {
        _ = try require(actor, .delegate)
        let target = try member(named: assignee)
        let i = try index(of: id)
        guard items[i].status.isActive else { throw WorkflowError.invalidState("\(id) is already closed") }

        items[i].owner = target.name
        items[i].status = .delegated
        ledger.record(actor: actor, action: "delegated", subject: id, detail: "to \(target.name). \(note)", at: now)
        notify(target.name, "\(actor) delegated “\(items[i].title)” to you. Next step: \(items[i].nextStep). \(note)", at: now)
        hasUnsavedChanges = true
    }

    /// An assistant finishes preparing an item and hands it back for a decision.
    public mutating func submitForDecision(_ id: String, by actor: String, summary: String,
                                           decider: String, at now: Date = Date()) throws {
        _ = try require(actor, .prepareDraft)
        let i = try index(of: id)
        guard items[i].status.isActive else { throw WorkflowError.invalidState("\(id) is already closed") }
        let deciderMember = try member(named: decider)
        guard StudioAccessPolicy.check(deciderMember, .decide).isAllowed else {
            throw WorkflowError.notAuthorized("\(decider) cannot make decisions")
        }

        items[i].owner = decider
        items[i].status = .awaitingDecision
        ledger.record(actor: actor, action: "submitted", subject: id, detail: summary, at: now)
        notify(decider, "Decision needed on “\(items[i].title)”: \(summary)", at: now)
        hasUnsavedChanges = true
    }

    public mutating func decide(_ id: String, approve: Bool, by actor: String,
                                reason: String = "", at now: Date = Date()) throws {
        _ = try require(actor, .decide)
        let i = try index(of: id)
        guard items[i].status == .awaitingDecision else {
            throw WorkflowError.invalidState("\(id) is not awaiting a decision")
        }
        items[i].status = approve ? .done : .declined
        ledger.record(actor: actor, action: approve ? "approved" : "declined", subject: id, detail: reason, at: now)
        hasUnsavedChanges = true
    }

    public mutating func complete(_ id: String, by actor: String, at now: Date = Date()) throws {
        let member = try member(named: actor)
        let i = try index(of: id)
        guard items[i].owner == member.name || StudioAccessPolicy.check(member, .decide).isAllowed else {
            throw WorkflowError.notAuthorized("only the owner of \(id) or a decision-maker can complete it")
        }
        guard items[i].status.isActive else { throw WorkflowError.invalidState("\(id) is already closed") }
        items[i].status = .done
        ledger.record(actor: actor, action: "completed", subject: id, at: now)
        hasUnsavedChanges = true
    }

    // MARK: Saving

    public enum SaveOutcome: Equatable, Sendable {
        case saved
        /// The save failed; nothing in memory was lost and it can be retried.
        case failedDraftKept(recovery: String)
    }

    public mutating func save(to store: any WorkspaceStore) -> SaveOutcome {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            var snapshot = self
            snapshot.hasUnsavedChanges = false
            try store.write(try encoder.encode(snapshot))
            hasUnsavedChanges = false
            return .saved
        } catch {
            return .failedDraftKept(recovery: "Your changes are still here and were not lost. "
                                    + "Saving failed (\(error.localizedDescription)); check storage and save again.")
        }
    }

    public static func load(from store: any WorkspaceStore) throws -> ExecutiveWorkspace? {
        guard let data = try store.read() else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(ExecutiveWorkspace.self, from: data)
    }
}

// MARK: - Storage

public protocol WorkspaceStore: Sendable {
    func write(_ data: Data) throws
    func read() throws -> Data?
}

/// Saves the workspace as JSON on disk, replacing the file atomically.
public struct FileWorkspaceStore: WorkspaceStore {
    public let url: URL

    public init(url: URL) { self.url = url }

    public func write(_ data: Data) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    public func read() throws -> Data? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }
}
