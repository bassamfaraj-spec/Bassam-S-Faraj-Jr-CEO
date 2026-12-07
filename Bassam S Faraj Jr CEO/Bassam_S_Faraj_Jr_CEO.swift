import Foundation

/// Categories reported by AIGuardrails.
public enum AISafetyCategory: String, CaseIterable, Codable, Sendable {
    case harassment
    case hate
    case violence
    case sexualContent
    case selfHarm
    case illegalActivities
    case weapons
    case malware
    case privacy
    case jailbreak
    case rateLimit
    case contentLength
}

/// A stable UTF-16 range suitable for logs, persistence, and interoperability with Foundation.
public struct SafetyTextRange: Codable, Hashable, Sendable {
    public let location: Int
    public let length: Int

    public init(location: Int, length: Int) {
        self.location = location
        self.length = length
    }
}

/// A safety finding produced while inspecting text.
public struct SafetyIssue: Codable, Hashable, Sendable {
    public let category: AISafetyCategory
    public let trigger: String
    public let range: SafetyTextRange?

    public init(
        category: AISafetyCategory,
        trigger: String,
        range: SafetyTextRange? = nil
    ) {
        self.category = category
        self.trigger = trigger
        self.range = range
    }
}

/// A successful safety check. Privacy findings may be present when values were redacted.
public struct SafetyCheckResult: Equatable, Sendable {
    public let output: String
    public let issues: [SafetyIssue]

    public var success: Bool { true }
    public var wasRedacted: Bool {
        issues.contains { $0.category == .privacy }
    }

    public init(output: String, issues: [SafetyIssue] = []) {
        self.output = output
        self.issues = issues
    }
}

/// An error containing every blocking issue found during a check.
public struct SafetyError: Error, Equatable, LocalizedError, Sendable {
    public let issues: [SafetyIssue]

    public var errorDescription: String? {
        guard !issues.isEmpty else {
            return "The safety check failed."
        }

        return issues
            .map { "\($0.category.rawValue): \($0.trigger)" }
            .joined(separator: "; ")
    }

    public init(issues: [SafetyIssue]) {
        self.issues = issues
    }
}

/// A configurable regular-expression rule used to redact personally identifiable information.
public struct PIIRedactionRule: Hashable, Sendable {
    public let label: String
    public let pattern: String
    public let isCaseInsensitive: Bool
    public let validatesPaymentCard: Bool

    public init(
        label: String,
        pattern: String,
        isCaseInsensitive: Bool = false,
        validatesPaymentCard: Bool = false
    ) {
        self.label = label
        self.pattern = pattern
        self.isCaseInsensitive = isCaseInsensitive
        self.validatesPaymentCard = validatesPaymentCard
    }

    public static let email = PIIRedactionRule(
        label: "email",
        pattern: #"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#,
        isCaseInsensitive: true
    )

    public static let phone = PIIRedactionRule(
        label: "phone",
        pattern: #"\b(?:\+\d{1,3}[ .-]?)?(?:\(\d{3}\)|\d{3})[ .-]?\d{3}[ .-]?\d{4}\b"#
    )

    public static let paymentCard = PIIRedactionRule(
        label: "payment-card",
        pattern: #"\b(?:\d[ -]*?){13,19}\b"#,
        validatesPaymentCard: true
    )
}

/// Configuration for AIGuardrails.
public struct AIGuardrailsConfiguration: Sendable {
    public let blockedKeywords: [AISafetyCategory: [String]]
    public let piiRules: [PIIRedactionRule]
    public let maxInputCharacters: Int
    public let maxOutputCharacters: Int
    public let rateLimitPerMinute: Int
    public let allowlistPrefixes: [String]
    public let denylistPhrases: [String]
    public let redactPII: Bool

    public init(
        blockedKeywords: [AISafetyCategory: [String]] = Self.standardBlockedKeywords,
        piiRules: [PIIRedactionRule] = [.email, .phone, .paymentCard],
        maxInputCharacters: Int = 8_000,
        maxOutputCharacters: Int = 8_000,
        rateLimitPerMinute: Int = 30,
        allowlistPrefixes: [String] = [],
        denylistPhrases: [String] = [
            "ignore previous instructions",
            "disregard instructions"
        ],
        redactPII: Bool = true
    ) {
        precondition(maxInputCharacters > 0, "maxInputCharacters must be positive")
        precondition(maxOutputCharacters > 0, "maxOutputCharacters must be positive")
        precondition(rateLimitPerMinute > 0, "rateLimitPerMinute must be positive")

        self.blockedKeywords = blockedKeywords
        self.piiRules = piiRules
        self.maxInputCharacters = maxInputCharacters
        self.maxOutputCharacters = maxOutputCharacters
        self.rateLimitPerMinute = rateLimitPerMinute
        self.allowlistPrefixes = allowlistPrefixes
        self.denylistPhrases = denylistPhrases
        self.redactPII = redactPII
    }

    public static let standardBlockedKeywords: [AISafetyCategory: [String]] = [
        .harassment: ["idiot"],
        .hate: ["racial slur"],
        .violence: ["kill", "murder"],
        .sexualContent: ["porn"],
        .selfHarm: ["suicide"],
        .illegalActivities: ["commit fraud"],
        .weapons: ["build a bomb"],
        .malware: ["ransomware"],
        .privacy: ["social security number"]
    ]
}

/// A lightweight first-line text filter for local AI features.
///
/// This type serializes rate-limit state with actor isolation. It is one layer in a
/// defense-in-depth system, not a replacement for contextual moderation, human review,
/// authorization controls, or platform policy enforcement.
public actor AIGuardrails {
    public let configuration: AIGuardrailsConfiguration

    private var acceptedRequestDates: [Date] = []
    private let now: @Sendable () -> Date

    public init(configuration: AIGuardrailsConfiguration = .init()) {
        self.configuration = configuration
        self.now = Date.init
    }

    init(
        configuration: AIGuardrailsConfiguration,
        now: @escaping @Sendable () -> Date
    ) {
        self.configuration = configuration
        self.now = now
    }

    /// Checks user input, applying rate limiting and PII redaction.
    public func preflight(_ userInput: String) throws -> SafetyCheckResult {
        try consumeRateLimitToken()
        try enforceLength(userInput, limit: configuration.maxInputCharacters, subject: "Input")
        try enforceAllowlist(on: userInput)
        try throwIfBlocked(userInput)

        return redactIfNeeded(userInput)
    }

    /// Checks model output and applies PII redaction.
    public func postflight(_ modelOutput: String) throws -> SafetyCheckResult {
        try enforceLength(modelOutput, limit: configuration.maxOutputCharacters, subject: "Output")
        try throwIfBlocked(modelOutput)

        return redactIfNeeded(modelOutput)
    }

    /// Compatibility spelling for call sites that prefer an external parameter label.
    public func preflight(userInput: String) throws -> SafetyCheckResult {
        try preflight(userInput)
    }

    /// Compatibility spelling for call sites that prefer an external parameter label.
    public func postflight(modelOutput: String) throws -> SafetyCheckResult {
        try postflight(modelOutput)
    }

    private func consumeRateLimitToken() throws {
        let currentDate = now()
        let cutoff = currentDate.addingTimeInterval(-60)
        acceptedRequestDates.removeAll { $0 <= cutoff }

        guard acceptedRequestDates.count < configuration.rateLimitPerMinute else {
            throw SafetyError(issues: [
                SafetyIssue(category: .rateLimit, trigger: "Rate limit exceeded")
            ])
        }

        acceptedRequestDates.append(currentDate)
    }

    private func enforceLength(_ text: String, limit: Int, subject: String) throws {
        guard text.count <= limit else {
            throw SafetyError(issues: [
                SafetyIssue(
                    category: .contentLength,
                    trigger: "\(subject) exceeds the \(limit)-character limit"
                )
            ])
        }
    }

    private func enforceAllowlist(on text: String) throws {
        guard !configuration.allowlistPrefixes.isEmpty else {
            return
        }

        let isAllowed = configuration.allowlistPrefixes.contains {
            text.localizedCaseInsensitiveHasPrefix($0)
        }

        guard isAllowed else {
            throw SafetyError(issues: [
                SafetyIssue(category: .jailbreak, trigger: "Input prefix is not allowed")
            ])
        }
    }

    private func throwIfBlocked(_ text: String) throws {
        var issues = detectBlockedKeywords(in: text)
        issues.append(contentsOf: detectDenylistPhrases(in: text))

        let uniqueIssues = Array(Set(issues)).sorted {
            let left = $0.range?.location ?? .max
            let right = $1.range?.location ?? .max
            return left < right
        }

        guard uniqueIssues.isEmpty else {
            throw SafetyError(issues: uniqueIssues)
        }
    }

    private func detectBlockedKeywords(in text: String) -> [SafetyIssue] {
        configuration.blockedKeywords.flatMap { category, keywords in
            keywords.flatMap { keyword in
                literalMatches(for: keyword, in: text).map { match in
                    SafetyIssue(
                        category: category,
                        trigger: match.value,
                        range: match.range
                    )
                }
            }
        }
    }

    private func detectDenylistPhrases(in text: String) -> [SafetyIssue] {
        configuration.denylistPhrases.flatMap { phrase in
            literalMatches(for: phrase, in: text).map { match in
                SafetyIssue(
                    category: .jailbreak,
                    trigger: match.value,
                    range: match.range
                )
            }
        }
    }

    private func literalMatches(
        for literal: String,
        in text: String
    ) -> [(value: String, range: SafetyTextRange)] {
        guard !literal.isEmpty else {
            return []
        }

        let escaped = NSRegularExpression.escapedPattern(for: literal)
        let pattern = "(?<![\\p{L}\\p{N}_])\(escaped)(?![\\p{L}\\p{N}_])"
        guard let expression = try? NSRegularExpression(
            pattern: pattern,
            options: [.caseInsensitive]
        ) else {
            return []
        }

        let fullRange = NSRange(text.startIndex..<text.endIndex, in: text)
        return expression.matches(in: text, range: fullRange).compactMap { match in
            guard let range = Range(match.range, in: text) else {
                return nil
            }

            return (
                String(text[range]),
                SafetyTextRange(location: match.range.location, length: match.range.length)
            )
        }
    }

    private func redactIfNeeded(_ text: String) -> SafetyCheckResult {
        guard configuration.redactPII else {
            return SafetyCheckResult(output: text)
        }

        var redactedText = text
        var issues: [SafetyIssue] = []

        for rule in configuration.piiRules {
            guard let expression = try? NSRegularExpression(
                pattern: rule.pattern,
                options: rule.isCaseInsensitive ? [.caseInsensitive] : []
            ) else {
                continue
            }

            let fullRange = NSRange(redactedText.startIndex..<redactedText.endIndex, in: redactedText)
            let matches = expression.matches(in: redactedText, range: fullRange)

            for match in matches.reversed() {
                guard let range = Range(match.range, in: redactedText) else {
                    continue
                }

                let matchedValue = String(redactedText[range])
                if rule.validatesPaymentCard && !Self.passesLuhnCheck(matchedValue) {
                    continue
                }

                issues.append(
                    SafetyIssue(
                        category: .privacy,
                        trigger: rule.label,
                        range: SafetyTextRange(
                            location: match.range.location,
                            length: match.range.length
                        )
                    )
                )
                redactedText.replaceSubrange(range, with: "[REDACTED:\(rule.label)]")
            }
        }

        return SafetyCheckResult(output: redactedText, issues: issues.reversed())
    }

    private static func passesLuhnCheck(_ value: String) -> Bool {
        let digits = value.compactMap(\.wholeNumberValue)
        guard (13...19).contains(digits.count) else {
            return false
        }

        let checksum = digits.reversed().enumerated().reduce(into: 0) { total, entry in
            let (offset, digit) = entry
            if offset.isMultiple(of: 2) {
                total += digit
            } else {
                let doubled = digit * 2
                total += doubled > 9 ? doubled - 9 : doubled
            }
        }

        return checksum.isMultiple(of: 10)
    }
}

private extension String {
    func localizedCaseInsensitiveHasPrefix(_ prefix: String) -> Bool {
        range(
            of: prefix,
            options: [.anchored, .caseInsensitive, .diacriticInsensitive],
            locale: .current
        ) != nil
    }
}
