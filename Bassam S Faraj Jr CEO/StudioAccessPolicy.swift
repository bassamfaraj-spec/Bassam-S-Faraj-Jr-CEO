//
//  StudioAccessPolicy.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  Who may do what. Assistants prepare and act within their permissions;
//  executive decisions, publication, outreach and money movement require the
//  authorized role — and external actions also require an owner approval.
//

import Foundation

public enum StudioRole: String, Codable, CaseIterable, Sendable {
    case owner
    case executive
    case assistant
    case viewer
}

public enum StudioPermission: String, Codable, CaseIterable, Sendable {
    case view
    case prepareDraft
    case delegate
    case decide
    case approve
    /// Posting, publishing or outreach outside the studio.
    case publishExternally
    /// Any real-money payment, payout or transfer.
    case moveMoney

    /// Actions that touch the outside world and must also carry an approval.
    public var isExternal: Bool { self == .publishExternally || self == .moveMoney }
}

public struct StudioMember: Codable, Hashable, Sendable {
    public let name: String
    public let role: StudioRole

    public init(name: String, role: StudioRole) {
        self.name = name
        self.role = role
    }
}

public enum AccessDecision: Equatable, Sendable {
    case allowed
    case denied(reason: String)

    public var isAllowed: Bool { self == .allowed }
}

public enum StudioAccessPolicy {
    public static func permissions(for role: StudioRole) -> Set<StudioPermission> {
        switch role {
        case .owner: return Set(StudioPermission.allCases)
        case .executive: return [.view, .prepareDraft, .delegate, .decide, .approve]
        case .assistant: return [.view, .prepareDraft]
        case .viewer: return [.view]
        }
    }

    /// Checks a member against a permission. External permissions are refused
    /// unless `ownerApproved` is true, even for the owner, so nothing reaches
    /// the outside world straight from a draft.
    public static func check(_ member: StudioMember, _ permission: StudioPermission,
                             ownerApproved: Bool = false) -> AccessDecision {
        guard permissions(for: member.role).contains(permission) else {
            return .denied(reason: "\(member.name) (\(member.role.rawValue)) may not \(permission.rawValue)")
        }
        if permission.isExternal && !ownerApproved {
            return .denied(reason: "\(permission.rawValue) requires an explicit owner approval first")
        }
        return .allowed
    }
}
