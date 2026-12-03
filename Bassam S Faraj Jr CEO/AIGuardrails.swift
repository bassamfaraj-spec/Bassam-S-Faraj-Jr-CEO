//
//  AIGuardrails.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  Shared safety layer: PII redaction, payment-card (Luhn) validation and
//  actor-isolated rate limiting. Every outbound notification in the studio is
//  passed through `AIGuardrails.sanitize(_:)` before it leaves the framework.
//

import Foundation

/// The kinds of personal data the guardrails know how to find and mask.
public enum PIIKind: String, Codable, CaseIterable, Sendable {
    case email
    case phone
    case socialSecurityNumber
    case paymentCard

    /// The placeholder written in place of a redacted value.
    public var placeholder: String {
        switch self {
        case .email: return "[EMAIL]"
        case .phone: return "[PHONE]"
        case .socialSecurityNumber: return "[SSN]"
        case .paymentCard: return "[CARD]"
        }
    }
}

/// The outcome of a redaction pass.
public struct RedactionResult: Equatable, Sendable {
    /// The text with every detected value replaced by its placeholder.
    public let text: String
    /// How many values of each kind were removed.
    public let counts: [PIIKind: Int]

    /// `true` when nothing had to be removed.
    public var isClean: Bool { counts.values.allSatisfy { $0 == 0 } }
}

public enum AIGuardrails {

    // MARK: Luhn

    /// Validates a number with the Luhn (mod 10) checksum used by payment cards.
    /// Spaces and dashes are ignored; any other non-digit makes it invalid.
    public static func passesLuhn(_ candidate: String) -> Bool {
        let digits = candidate.filter { $0 != " " && $0 != "-" }
        guard digits.count >= 12, digits.count <= 19,
              digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return false }

        var sum = 0
        for (index, character) in digits.reversed().enumerated() {
            var value = Int(String(character))!
            if index % 2 == 1 {
                value *= 2
                if value > 9 { value -= 9 }
            }
            sum += value
        }
        return sum % 10 == 0
    }

    // MARK: Redaction

    private static let patterns: [(PIIKind, String)] = [
        (.email, #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#),
        // Card candidates run first so their digits are not mistaken for phones.
        (.paymentCard, #"\b(?:\d[ -]?){11,18}\d\b"#),
        (.socialSecurityNumber, #"\b\d{3}-\d{2}-\d{4}\b"#),
        (.phone, #"(?<![\w])(?:\+?1[ .-]?)?(?:\(\d{3}\)|\d{3})[ .-]?\d{3}[ .-]?\d{4}\b"#),
    ]

    /// Finds and masks emails, phone numbers, US Social Security numbers and
    /// payment-card numbers. A digit run is only treated as a card when it
    /// passes the Luhn check, so order numbers and IDs survive untouched.
    public static func redact(_ text: String) -> RedactionResult {
        var output = text
        var counts: [PIIKind: Int] = [:]

        for (kind, pattern) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let source = output as NSString
            let matches = regex.matches(in: output, range: NSRange(location: 0, length: source.length))
            var rebuilt = ""
            var cursor = 0
            var removed = 0
            for match in matches {
                let value = source.substring(with: match.range)
                if kind == .paymentCard && !passesLuhn(value) { continue }
                rebuilt += source.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
                rebuilt += kind.placeholder
                cursor = match.range.location + match.range.length
                removed += 1
            }
            rebuilt += source.substring(from: cursor)
            output = rebuilt
            counts[kind] = removed
        }
        return RedactionResult(text: output, counts: counts)
    }

    /// Convenience used by notifications: only the redacted text.
    public static func sanitize(_ text: String) -> String { redact(text).text }
}

// MARK: - Rate limiting

/// A token-bucket rate limiter isolated in an actor so concurrent callers can
/// share it safely. Time is passed in explicitly, which keeps it testable.
public actor RateLimiter {
    public let capacity: Int
    public let refillPerSecond: Double

    private var buckets: [String: (tokens: Double, updated: Date)] = [:]

    public init(capacity: Int, refillPerSecond: Double) {
        precondition(capacity > 0, "capacity must be positive")
        precondition(refillPerSecond >= 0, "refill rate cannot be negative")
        self.capacity = capacity
        self.refillPerSecond = refillPerSecond
    }

    /// Spends one token for `key` if one is available.
    /// - Returns: `true` when the call is allowed.
    public func allow(_ key: String, at now: Date = Date()) -> Bool {
        var bucket = buckets[key] ?? (Double(capacity), now)
        let elapsed = max(0, now.timeIntervalSince(bucket.updated))
        bucket.tokens = min(Double(capacity), bucket.tokens + elapsed * refillPerSecond)
        bucket.updated = now

        let allowed = bucket.tokens >= 1
        if allowed { bucket.tokens -= 1 }
        buckets[key] = bucket
        return allowed
    }

    /// Whole tokens currently left for `key`.
    public func remaining(_ key: String, at now: Date = Date()) -> Int {
        guard let bucket = buckets[key] else { return capacity }
        let elapsed = max(0, now.timeIntervalSince(bucket.updated))
        return Int(min(Double(capacity), bucket.tokens + elapsed * refillPerSecond))
    }
}
