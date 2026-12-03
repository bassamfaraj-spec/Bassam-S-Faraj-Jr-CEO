//
//  DecisionLedger.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  Append-only, hash-chained record of every decision, approval, delegation
//  and fulfillment. Each entry stores the hash of the one before it, so any
//  edit to history is detectable with `verify()`.
//

import Foundation

public struct LedgerEntry: Codable, Equatable, Sendable, Identifiable {
    public let id: Int
    public let timestamp: Date
    public let actor: String
    public let action: String
    public let subject: String
    public let detail: String
    public let previousHash: String
    public let hash: String

    static func computeHash(id: Int, timestamp: Date, actor: String, action: String,
                            subject: String, detail: String, previousHash: String) -> String {
        let stamp = String(format: "%.3f", timestamp.timeIntervalSince1970)
        let fields = [String(id), stamp, actor, action, subject, detail, previousHash]
        // Unit separator keeps field boundaries unambiguous.
        return SHA256.hex(fields.joined(separator: "\u{1F}"))
    }
}

public enum LedgerIntegrity: Equatable, Sendable {
    case intact
    case broken(atEntry: Int)
}

public struct DecisionLedger: Codable, Equatable, Sendable {
    public static let genesisHash = String(repeating: "0", count: 64)

    public private(set) var entries: [LedgerEntry] = []

    public init() {}

    /// Appends a new, attributable, timestamped entry. Free text is passed
    /// through the guardrails so the permanent record never holds raw PII.
    @discardableResult
    public mutating func record(actor: String, action: String, subject: String,
                                detail: String = "", at timestamp: Date = Date()) -> LedgerEntry {
        let id = (entries.last?.id ?? 0) + 1
        let previous = entries.last?.hash ?? Self.genesisHash
        let cleanDetail = AIGuardrails.sanitize(detail)
        let hash = LedgerEntry.computeHash(id: id, timestamp: timestamp, actor: actor, action: action,
                                           subject: subject, detail: cleanDetail, previousHash: previous)
        let entry = LedgerEntry(id: id, timestamp: timestamp, actor: actor, action: action,
                                subject: subject, detail: cleanDetail, previousHash: previous, hash: hash)
        entries.append(entry)
        return entry
    }

    /// Re-computes the chain and reports the first entry that does not match.
    public func verify() -> LedgerIntegrity {
        var previous = Self.genesisHash
        for entry in entries {
            let expected = LedgerEntry.computeHash(id: entry.id, timestamp: entry.timestamp, actor: entry.actor,
                                                   action: entry.action, subject: entry.subject,
                                                   detail: entry.detail, previousHash: previous)
            if entry.previousHash != previous || entry.hash != expected { return .broken(atEntry: entry.id) }
            previous = entry.hash
        }
        return .intact
    }

    /// History for one subject, oldest first.
    public func history(for subject: String) -> [LedgerEntry] {
        entries.filter { $0.subject == subject }
    }
}
