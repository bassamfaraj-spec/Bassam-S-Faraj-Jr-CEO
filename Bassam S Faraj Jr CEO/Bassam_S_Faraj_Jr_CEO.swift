//
//  Bassam_S_Faraj_Jr_CEO.swift
//  Bassam S Faraj Jr CEO
//
//  Created by Bassam Faraj on 9/16/26.
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

/// Namespace and version information for the executive workflow framework.
///
/// Modules:
/// - ``AIGuardrails`` and ``RateLimiter`` — PII redaction, Luhn checks, rate limiting
/// - ``DecisionLedger`` — hash-chained, attributable decision history
/// - ``StudioAccessPolicy`` — roles, permissions and the owner-approval gate
/// - ``ExecutiveWorkspace`` — the CEO daily review, delegation and decisions
/// - ``StudioPortfolio`` — BSFJ Studio projects, task lanes and approval queue
/// - ``TermLedger`` — term governance with the Good / Bad / Ugly gate
/// - ``SentinelReadiness`` — device readiness checks and JSON report
/// - ``StudioRegistry`` — opening new studios with their own plans and approvals
public enum ExecutiveWorkflowCore {
    public static let version = "1.1.0-beta.1"
    public static let owner = "Bassam S Faraj Jr"
    public static let copyright = "© 2026 Bassam S Faraj Jr. All rights reserved."
}
