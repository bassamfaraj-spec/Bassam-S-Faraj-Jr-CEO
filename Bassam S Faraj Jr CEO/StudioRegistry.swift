//
//  StudioRegistry.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  Lets the owner open new studios. Each studio has its own portfolio,
//  approval queue and ledger, and starts with a starter plan of draft tasks
//  for its kind of work. External actions stay behind the owner-approval gate.
//

import Foundation

public enum StudioKind: String, Codable, CaseIterable, Sendable {
    case music
    case film
    case invention
    case brand
    case software
    case civic

    public var displayName: String {
        switch self {
        case .music: return "Music & Sound"
        case .film: return "Film & Television"
        case .invention: return "Invention Lab"
        case .brand: return "Brand & Media"
        case .software: return "Software & Apps"
        case .civic: return "Civic & Community"
        }
    }

    /// Draft tasks every new studio of this kind starts with.
    public var starterTasks: [String] {
        switch self {
        case .music:
            return ["Write the production brief", "Record and comp vocals", "Mix and master",
                    "Prepare release metadata and rights checklist", "Draft cover-art direction"]
        case .film:
            return ["Write the logline and one-page synopsis", "Build the series or film bible",
                    "Draft the pilot or feature script", "Draft an assumption-based budget",
                    "Prepare a private pitch deck"]
        case .invention:
            return ["Write the problem statement", "Plan the prior-art search", "Sketch the first prototype",
                    "Draft the invention disclosure for counsel review", "Compare commercialization paths"]
        case .brand:
            return ["Draft brand positioning and visual direction", "Write platform-neutral profile copy",
                    "Define audience, platform and consent checklist", "Plan the content calendar",
                    "List publishing prerequisites for approval"]
        case .software:
            return ["Write the product brief and acceptance criteria", "Design the core screens",
                    "Build the first working version", "Write automated tests", "Prepare release notes"]
        case .civic:
            return ["Write the proposal brief and evidence gaps", "Review legal structure and public-sector path",
                    "Define one measurable pilot", "Create the stakeholder checklist",
                    "Draft privacy-by-design requirements"]
        }
    }
}

public struct Studio: Codable, Equatable, Identifiable, Sendable {
    public var id: String { code }
    public let code: String
    public let name: String
    public let kind: StudioKind
    public let mission: String
    public let lead: String
    public let opened: Date
    public var portfolio: StudioPortfolio
}

public enum StudioRegistryError: Error, Equatable, CustomStringConvertible {
    case notAuthorized(String)
    case invalidCode(String)
    case duplicate(String)
    case emptyName
    case unknown(String)

    public var description: String {
        switch self {
        case .notAuthorized(let reason): return "Not authorized: \(reason)"
        case .invalidCode(let code): return "Studio code \(code) must be upper-case letters, digits and dashes"
        case .duplicate(let code): return "A studio with code \(code) already exists"
        case .emptyName: return "A studio needs a name"
        case .unknown(let code): return "No studio with code \(code)"
        }
    }
}

public struct StudioRegistry: Codable, Equatable, Sendable {
    public private(set) var studios: [Studio] = []
    public private(set) var ledger = DecisionLedger()

    public init() {}

    public static func isValidCode(_ code: String) -> Bool {
        code.range(of: #"^[A-Z0-9]+(?:-[A-Z0-9]+)*$"#, options: .regularExpression) != nil
    }

    /// Makes a studio code from a name, e.g. "Echo Sound Studio" → "ECHO-SOUND-STUDIO".
    public static func code(for name: String) -> String {
        name.uppercased()
            .map { $0.isASCII && ($0.isLetter || $0.isNumber) ? String($0) : "-" }
            .joined()
            .split(separator: "-").joined(separator: "-")
    }

    public func studio(_ code: String) -> Studio? { studios.first { $0.code == code } }

    /// Opens a new studio. Only the owner can do this.
    @discardableResult
    public mutating func open(name: String, kind: StudioKind, mission: String = "", code: String? = nil,
                              lead: String? = nil, by member: StudioMember, at now: Date = Date()) throws -> Studio {
        guard member.role == .owner else {
            throw StudioRegistryError.notAuthorized("only the owner can open a studio")
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw StudioRegistryError.emptyName }
        let studioCode = code ?? Self.code(for: trimmed)
        guard Self.isValidCode(studioCode) else { throw StudioRegistryError.invalidCode(studioCode) }
        guard studio(studioCode) == nil else { throw StudioRegistryError.duplicate(studioCode) }

        let projectCode = "\(studioCode)-01"
        let project = StudioProject(code: projectCode, title: trimmed, status: "Opened",
                                    priority: .medium, lane: kind.rawValue)
        let tasks = kind.starterTasks.enumerated().map {
            StudioTask(id: $0.offset + 1, projectCode: projectCode, title: $0.element, state: .pending)
        }
        let launchReview = ApprovalRequest(id: 1, projectCode: projectCode, title: "Public launch review",
                                           detail: "Review copy, rights and targets before any posting, outreach or payment.",
                                           state: .pending)
        let studio = Studio(code: studioCode, name: trimmed, kind: kind,
                            mission: mission.isEmpty ? "A \(kind.displayName) studio of \(ExecutiveWorkflowCore.owner)." : mission,
                            lead: lead ?? member.name, opened: now,
                            portfolio: StudioPortfolio(projects: [project], tasks: tasks, approvals: [launchReview]))
        studios.append(studio)
        ledger.record(actor: member.name, action: "studio opened", subject: studioCode,
                      detail: "\(trimmed) (\(kind.displayName))", at: now)
        return studio
    }

    /// Replaces a studio's portfolio after work on it (task updates, approvals).
    public mutating func update(_ code: String, by member: StudioMember, at now: Date = Date(),
                                _ change: (inout StudioPortfolio) throws -> Void) throws {
        guard let index = studios.firstIndex(where: { $0.code == code }) else { throw StudioRegistryError.unknown(code) }
        try change(&studios[index].portfolio)
        ledger.record(actor: member.name, action: "studio updated", subject: code, at: now)
    }
}

extension StudioRegistry {
    /// The flagship studio plus the new studios opened December 7, 2026.
    public static func founding(owner: StudioMember, at now: Date) -> StudioRegistry {
        var registry = StudioRegistry()
        let plan: [(String, String, StudioKind, String)] = [
            ("BSFJ Studio", "BSFJ", .software,
             "Flagship studio: Studio OS and the cross-studio portfolio carried over on October 1, 2026."),
            ("BSFJ Sound Studio", "BSFJ-SOUND", .music, "Original music, starting with Echo Frequency."),
            ("BSFJ Screen Studio", "BSFJ-SCREEN", .film, "Original series and film, starting with Metasphere."),
            ("BSFJ Invention Lab", "BSFJ-LAB", .invention, "Original inventions, starting with NovaLatch."),
            ("Bassam Going Beyond Media", "BSFJ-MEDIA", .brand, "The personal brand and its channels."),
            ("Ohio Silicon State Studio", "BSFJ-OHIO", .civic,
             "Independent proposal work for the Ohio Silicon State Initiative."),
        ]
        for (name, code, kind, mission) in plan {
            _ = try? registry.open(name: name, kind: kind, mission: mission, code: code, by: owner, at: now)
        }
        // The flagship keeps the real carryover records rather than a starter plan.
        try? registry.update("BSFJ", by: owner, at: now) { $0 = .carryover }
        return registry
    }
}
