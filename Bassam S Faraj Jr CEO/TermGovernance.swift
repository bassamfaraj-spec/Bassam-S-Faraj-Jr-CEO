//
//  TermGovernance.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  Implements TERM-GOVERNANCE-LEDGER.md: a canonical entry per term,
//  admissibility checks, the Good / Bad / Ugly gate, HOLD-based
//  auto-remediation, version locking on approval and a full audit trail.
//

import Foundation

public struct TermEntry: Codable, Equatable, Sendable {
    public let id: String
    public let spelling: String
    public let meaning: String
    public let owner: String
    public let scope: String
    public let submitted: Date

    /// `TERM-YYYY-MM-DD-<SLUG>` where the slug is upper-case letters, digits and dashes.
    public static func isValidID(_ id: String) -> Bool {
        id.range(of: #"^TERM-\d{4}-\d{2}-\d{2}-[A-Z0-9]+(?:-[A-Z0-9]+)*$"#, options: .regularExpression) != nil
    }

    public static func makeID(spelling: String, date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        let slug = spelling.uppercased()
            .map { $0.isASCII && ($0.isLetter || $0.isNumber) ? String($0) : "-" }
            .joined()
            .split(separator: "-").joined(separator: "-")
        return "TERM-\(formatter.string(from: date))-\(slug)"
    }
}

/// Evidence supplied for the admissibility checks.
public struct TermEvidence: Codable, Equatable, Sendable {
    /// `nil` until a legal/compliance review has been documented.
    public var legalCleared: Bool?
    /// Known high legal or reputational exposure.
    public var highExposure: Bool
    /// Links or references showing business relevance.
    public var notabilityLinks: [String]
    /// Whether the spelling follows official name/brand usage rules.
    public var namingAligned: Bool

    public init(legalCleared: Bool? = nil, highExposure: Bool = false,
                notabilityLinks: [String] = [], namingAligned: Bool = true) {
        self.legalCleared = legalCleared
        self.highExposure = highExposure
        self.notabilityLinks = notabilityLinks
        self.namingAligned = namingAligned
    }
}

public enum GateResult: String, Codable, Sendable {
    case good = "GOOD"
    case bad = "BAD"
    case ugly = "UGLY"
}

public enum TermStatus: String, Codable, Sendable {
    case hold = "HOLD"
    case approved = "APPROVED"
    case blocked = "BLOCKED"
}

public struct AuditRecord: Codable, Equatable, Sendable {
    public let timestamp: Date
    public let touchpoint: String
    public let result: String
    public let notes: String
}

public struct TermRecord: Codable, Equatable, Sendable {
    public let entry: TermEntry
    public var evidence: TermEvidence
    public var status: TermStatus
    public var gate: GateResult
    public var failures: [String]
    public var approvedAt: Date?
    public var version: Int
    public var locked: Bool
    public var nextRevalidation: Date?
    public var audit: [AuditRecord]
}

public enum TermGovernanceError: Error, Equatable {
    case invalidID(String)
    case duplicate(String)
    case unknown(String)
    case locked(String)
}

public struct TermLedger: Codable, Equatable, Sendable {
    public private(set) var records: [String: TermRecord] = [:]
    public var revalidationInterval: TimeInterval = 180 * 24 * 60 * 60

    public init() {}

    /// Runs the three admissibility checks and the gate.
    public static func evaluate(_ evidence: TermEvidence) -> (gate: GateResult, failures: [String]) {
        if evidence.highExposure || evidence.legalCleared == false {
            return (.ugly, ["Legal: high legal/reputational exposure — block and escalate"])
        }
        var failures: [String] = []
        if evidence.legalCleared == nil { failures.append("Legal: conflict/compliance review not documented — hold publication") }
        if evidence.notabilityLinks.isEmpty { failures.append("Notability: no business-relevance evidence — return for evidence") }
        if !evidence.namingAligned { failures.append("Naming: does not follow official usage rules — return for rename") }
        return (failures.isEmpty ? .good : .bad, failures)
    }

    /// Creates the canonical entry and immediately runs admissibility.
    @discardableResult
    public mutating func submit(_ entry: TermEntry, evidence: TermEvidence = TermEvidence(),
                                at now: Date = Date()) throws -> TermRecord {
        guard TermEntry.isValidID(entry.id) else { throw TermGovernanceError.invalidID(entry.id) }
        guard records[entry.id] == nil else { throw TermGovernanceError.duplicate(entry.id) }
        var record = TermRecord(entry: entry, evidence: evidence, status: .hold, gate: .bad, failures: [],
                                approvedAt: nil, version: 1, locked: false, nextRevalidation: nil, audit: [])
        record.audit.append(AuditRecord(timestamp: now, touchpoint: "Canonical entry created", result: "Complete",
                                        notes: "Single spelling “\(entry.spelling)” captured"))
        Self.apply(&record, at: now, interval: revalidationInterval)
        records[entry.id] = record
        return record
    }

    /// Accepts a correction package and re-runs every check.
    @discardableResult
    public mutating func resubmit(_ id: String, evidence: TermEvidence, at now: Date = Date()) throws -> TermRecord {
        guard var record = records[id] else { throw TermGovernanceError.unknown(id) }
        guard !record.locked else { throw TermGovernanceError.locked(id) }
        record.evidence = evidence
        record.version += 1
        record.audit.append(AuditRecord(timestamp: now, touchpoint: "Correction package received", result: "Complete",
                                        notes: "Version \(record.version)"))
        Self.apply(&record, at: now, interval: revalidationInterval)
        records[id] = record
        return record
    }

    private static func apply(_ record: inout TermRecord, at now: Date, interval: TimeInterval) {
        let (gate, failures) = evaluate(record.evidence)
        record.gate = gate
        record.failures = failures
        let passed = gate == .good
        record.audit.append(AuditRecord(timestamp: now, touchpoint: "Admissibility checks",
                                        result: passed ? "Passed" : "Failed",
                                        notes: passed ? "Legal, notability and naming passed" : failures.joined(separator: "; ")))
        switch gate {
        case .good:
            record.status = .approved
            record.approvedAt = now
            record.locked = true
            record.nextRevalidation = now.addingTimeInterval(interval)
            for touchpoint in ["Registry update", "Workflow/rules mapping", "Backward/forward validation"] {
                record.audit.append(AuditRecord(timestamp: now, touchpoint: touchpoint, result: "Complete", notes: ""))
            }
            record.audit.append(AuditRecord(timestamp: now, touchpoint: "Finalization", result: "Locked",
                                            notes: "Version \(record.version) approved"))
        case .bad, .ugly:
            record.status = gate == .ugly ? .blocked : .hold
            let reason = "Blocked by \(record.status.rawValue) status"
            record.audit.append(AuditRecord(timestamp: now, touchpoint: "Owner flagged", result: "Notified",
                                            notes: "\(record.entry.owner): correction package required"))
            record.audit.append(AuditRecord(timestamp: now, touchpoint: "Registry update", result: "Blocked", notes: reason))
            record.audit.append(AuditRecord(timestamp: now, touchpoint: "Workflow/rules mapping", result: "Blocked", notes: reason))
            record.audit.append(AuditRecord(timestamp: now, touchpoint: "Backward/forward validation", result: "Deferred",
                                            notes: "Runs after admissibility passes"))
        }
    }

    /// Forward validation: finds uses of an approved term in `text` whose
    /// spelling differs from the canonical one (e.g. "RodaMatic").
    public func nonCanonicalUses(in text: String) -> [(found: String, canonical: String)] {
        var hits: [(String, String)] = []
        for record in records.values where record.status == .approved {
            let canonical = record.entry.spelling
            let pattern = "\\b" + NSRegularExpression.escapedPattern(for: canonical) + "\\b"
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { continue }
            let ns = text as NSString
            for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                let found = ns.substring(with: match.range)
                if found != canonical { hits.append((found, canonical)) }
            }
        }
        return hits
    }

    /// Approved records whose periodic revalidation date has passed.
    public func dueForRevalidation(at now: Date = Date()) -> [TermRecord] {
        records.values.filter { ($0.nextRevalidation ?? .distantFuture) <= now }.sorted { $0.entry.id < $1.entry.id }
    }
}

extension TermLedger {
    /// The ledger as recorded on 2026-10-07: Rodamatic on HOLD, evidence pending.
    public static var current: TermLedger {
        var ledger = TermLedger()
        let submitted = ISO8601DateFormatter().date(from: "2026-10-07T23:31:22Z")!
        let entry = TermEntry(id: "TERM-2026-10-07-RODAMATIC", spelling: "Rodamatic",
                              meaning: "Candidate portfolio/system term pending legal and business validation",
                              owner: "Bassam S Faraj Jr", scope: "Proposed internal use until admissibility is complete",
                              submitted: submitted)
        _ = try? ledger.submit(entry, at: submitted)
        return ledger
    }
}
