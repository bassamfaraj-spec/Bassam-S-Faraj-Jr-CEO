//
//  StudioPortfolio.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  The BSFJ Studio project registry, task lanes and approval queue, seeded
//  with the October 1, 2026 carryover. External actions for a project stay
//  blocked until its approval request has been approved by the owner.
//

import Foundation

public struct StudioProject: Codable, Equatable, Identifiable, Sendable {
    public var id: String { code }
    public let code: String
    public let title: String
    public var status: String
    public var priority: ActionPriority
    public let lane: String
}

public enum StudioTaskState: String, Codable, Sendable {
    case pending
    case inProgress
    case done
}

public struct StudioTask: Codable, Equatable, Identifiable, Sendable {
    public let id: Int
    public let projectCode: String
    public let title: String
    public var state: StudioTaskState
}

public enum ApprovalState: String, Codable, Sendable {
    case pending
    case approved
    case rejected
}

public struct ApprovalRequest: Codable, Equatable, Identifiable, Sendable {
    public let id: Int
    public let projectCode: String
    public let title: String
    public let detail: String
    public var state: ApprovalState
    public var decidedBy: String?
    /// The external actions this approval unlocks. Every request so far is for
    /// publishing; a payout needs a request that names `moveMoney`.
    public var permits: [StudioPermission] = [.publishExternally]
}

public struct StudioPortfolio: Codable, Equatable, Sendable {
    public private(set) var projects: [StudioProject]
    public private(set) var tasks: [StudioTask]
    public private(set) var approvals: [ApprovalRequest]
    public private(set) var ledger = DecisionLedger()

    public init(projects: [StudioProject], tasks: [StudioTask], approvals: [ApprovalRequest]) {
        self.projects = projects
        self.tasks = tasks
        self.approvals = approvals
    }

    public func project(_ code: String) -> StudioProject? { projects.first { $0.code == code } }

    public func tasks(for code: String, state: StudioTaskState? = nil) -> [StudioTask] {
        tasks.filter { $0.projectCode == code && (state == nil || $0.state == state) }
    }

    public var pendingApprovals: [ApprovalRequest] { approvals.filter { $0.state == .pending } }

    public mutating func setTask(_ id: Int, to state: StudioTaskState, by member: StudioMember,
                                 at now: Date = Date()) throws {
        guard StudioAccessPolicy.check(member, .prepareDraft).isAllowed else {
            throw WorkflowError.notAuthorized("\(member.name) cannot update tasks")
        }
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { throw WorkflowError.unknownItem("task \(id)") }
        tasks[i].state = state
        ledger.record(actor: member.name, action: "task \(state.rawValue)", subject: "task-\(id)",
                      detail: tasks[i].title, at: now)
    }

    /// Only the owner can approve or reject a request in the queue. Apps call
    /// the signed-in form in OperatorAuth.swift; this one replays decisions the
    /// owner already made elsewhere (`ownerDecisions`), so it is internal.
    mutating func decide(approval id: Int, approve: Bool, by member: StudioMember,
                                at now: Date = Date()) throws {
        guard member.role == .owner else {
            throw WorkflowError.notAuthorized("only the owner decides approval requests")
        }
        guard let i = approvals.firstIndex(where: { $0.id == id }) else {
            throw WorkflowError.unknownItem("approval #\(id)")
        }
        guard approvals[i].state == .pending else { throw WorkflowError.invalidState("approval #\(id) is already decided") }
        approvals[i].state = approve ? .approved : .rejected
        approvals[i].decidedBy = member.name
        ledger.record(actor: member.name, action: approve ? "approval granted" : "approval rejected",
                      subject: "approval-\(id)", detail: approvals[i].title, at: now)
    }

    /// Whether a member may take an external action (posting, outreach,
    /// payments) for a project. Requires an approved request for that project
    /// that covers the action.
    public func authorizeExternal(_ permission: StudioPermission, project code: String,
                                  by member: StudioMember) -> AccessDecision {
        let approved = approvals.contains {
            $0.projectCode == code && $0.state == .approved && $0.permits.contains(permission)
        }
        return StudioAccessPolicy.check(member, permission, ownerApproved: approved)
    }
}

// MARK: - Carryover seed (BSFJ-STUDIO-CARRYOVER.md, 2026-10-01)

extension StudioPortfolio {
    public static var carryover: StudioPortfolio {
        let projects = [
            StudioProject(code: "MUS-01", title: "Echo Frequency", status: "Writing", priority: .high, lane: "P1"),
            StudioProject(code: "INV-01", title: "NovaLatch", status: "Concept", priority: .medium, lane: "P2"),
            StudioProject(code: "TV-01", title: "Metasphere", status: "Development", priority: .medium, lane: "P3"),
            StudioProject(code: "APP-01", title: "BSFJ Studio OS", status: "Prototype", priority: .high, lane: "P0"),
            StudioProject(code: "BRAND-01", title: "Bassam Going Beyond", status: "Drafting", priority: .high, lane: "B0"),
            StudioProject(code: "OH-01", title: "Ohio Silicon State Initiative", status: "Planning Draft",
                          priority: .high, lane: "O0/O1/O2"),
        ]

        let rows: [(Int, String, String)] = [
            (13, "APP-01", "P0.1 Audit current Studio features and produce launch-blocker checklist"),
            (14, "APP-01", "P0.2 QA Studio workflows and report reproducible issues"),
            (15, "APP-01", "P0.3 Draft operating-cost and revenue-path worksheet"),
            (1, "MUS-01", "Finalize vocal recording"),
            (2, "MUS-01", "Mix and master"),
            (3, "MUS-01", "Prepare release metadata"),
            (16, "MUS-01", "P1.1 Turn lyrics draft into production brief"),
            (17, "MUS-01", "P1.2 Draft cover-art direction and asset checklist"),
            (18, "MUS-01", "P1.3 Prepare metadata and rights-readiness checklist"),
            (19, "MUS-01", "P1.4 Draft music revenue-path worksheet and required inputs"),
            (4, "INV-01", "Prior-art search"),
            (5, "INV-01", "CAD prototype sketch"),
            (6, "INV-01", "Draft invention disclosure"),
            (20, "INV-01", "P2.1 Prepare prior-art and market-research plan"),
            (21, "INV-01", "P2.2 Organize disclosure draft and flag review gaps"),
            (22, "INV-01", "P2.3 Compare commercialization paths and required inputs"),
            (7, "TV-01", "Write pilot script"),
            (8, "TV-01", "Build series bible"),
            (9, "TV-01", "Budget estimate"),
            (23, "TV-01", "P3.1 Expand outline into pilot + series-bible plan"),
            (24, "TV-01", "P3.2 Draft production schedule and assumption-based budget template"),
            (25, "TV-01", "P3.3 Prepare private pitch and audience-positioning drafts"),
            (26, "TV-01", "P3.4 Draft TV revenue-path worksheet and required inputs"),
            (27, "BRAND-01", "B0.1 Draft brand positioning and visual direction"),
            (28, "BRAND-01", "B0.2 Prepare platform-neutral profile and launch copy"),
            (29, "BRAND-01", "B0.3 Draft one-to-one collaboration invitation template"),
            (30, "BRAND-01", "B0.4 Define audience/platform/consent checklist"),
            (31, "BRAND-01", "B0.5 Prepare brand revenue-path assumptions worksheet"),
            (32, "BRAND-01", "B0.6 Document platform integration and publishing prerequisites"),
            (33, "OH-01", "O0.1 Prepare executive brief with proposal status and evidence gaps"),
            (34, "OH-01", "O0.2 Review legal structure, public-sector path, and political separation"),
            (35, "OH-01", "O1.1 Define measurable Central Ohio pilot"),
            (36, "OH-01", "O1.2 Validate role families and employer demand"),
            (37, "OH-01", "O1.3 Draft non-dilutive and sponsor-funding options with decision gates"),
            (38, "OH-01", "O1.4 Prepare opt-in talent/partner expression-of-interest workflow"),
            (39, "OH-01", "O1.5 Draft transparent social launch and talent-interest copy"),
            (40, "OH-01", "O2.1 Scope transportation-access pilot and feasibility questions"),
            (41, "OH-01", "O2.2 Map civic app and Savings+ concept to privacy-by-design requirements"),
            (42, "OH-01", "O2.3 Create stakeholder and public-evidence checklist"),
            (43, "OH-01", "O2.4 Prepare review-ready brand/campaign visual direction"),
        ]
        let tasks = rows.map { StudioTask(id: $0.0, projectCode: $0.1, title: $0.2, state: .pending) }

        let approvals = [
            ApprovalRequest(id: 8, projectCode: "BRAND-01", title: "External Social Action Review",
                            detail: "Review final brand profile and any post/message target before external edits, posting, or outreach.",
                            state: .pending),
            ApprovalRequest(id: 9, projectCode: "OH-01", title: "Initiative Public Launch Review",
                            detail: "Review legal/public-sector/funding guardrails and public copy before any external launch action.",
                            state: .pending),
        ]
        return StudioPortfolio(projects: projects, tasks: tasks, approvals: approvals)
    }
}

// MARK: - Owner decisions since the carryover

extension StudioPortfolio {
    /// Decisions the owner has made since the carryover snapshot, applied in
    /// order through `decide`, so each one is checked and written to the ledger.
    public static let ownerDecisions: [(approval: Int, approve: Bool, on: String)] = [
        (8, true, "2026-12-06T20:35:00Z"), // BRAND-01 External Social Action Review, approved by the owner in chat
        (9, true, "2026-12-06T23:24:00Z"), // OH-01 Initiative Public Launch Review, approved by the owner in chat
    ]

    /// Tasks the owner has started, replayed through `setTask` so each start is
    /// checked and written to the ledger. On Dec 16 the owner asked for the
    /// flagship products to start together: one task in each project.
    public static let ownerStarts: [(task: Int, on: String)] = [
        (13, "2026-12-16T09:50:00Z"), // APP-01 P0.1 launch-blocker checklist
        (18, "2026-12-16T09:50:00Z"), // MUS-01 P1.3 metadata and rights-readiness checklist
        (20, "2026-12-16T09:50:00Z"), // INV-01 P2.1 prior-art and market-research plan
        (24, "2026-12-16T09:50:00Z"), // TV-01 P3.2 production schedule and budget template
        (32, "2026-12-16T09:50:00Z"), // BRAND-01 B0.6 platform integration and publishing prerequisites
        (33, "2026-12-16T09:50:00Z"), // OH-01 O0.1 executive brief with evidence gaps
        (34, "2026-12-17T06:58:00Z"), // OH-01 O0.2 legal structure, public-sector path, political separation
        (38, "2026-12-17T07:37:00Z"), // OH-01 O1.4 opt-in talent/partner expression-of-interest workflow
    ]

    /// The carryover portfolio with every recorded owner decision and start applied.
    public static var current: StudioPortfolio {
        var portfolio = carryover
        let owner = StudioMember(name: ExecutiveWorkflowCore.owner, role: .owner)
        let iso = ISO8601DateFormatter()
        for decision in ownerDecisions {
            try? portfolio.decide(approval: decision.approval, approve: decision.approve, by: owner,
                                  at: iso.date(from: decision.on) ?? Date())
        }
        for start in ownerStarts {
            try? portfolio.setTask(start.task, to: .inProgress, by: owner, at: iso.date(from: start.on) ?? Date())
        }
        return portfolio
    }
}
