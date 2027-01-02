//
//  WorkRegister.swift
//  Bassam S Faraj Jr CEO
//
//  The Faraj Release Desk work register (reviewed November 13, 2026), loaded
//  at run time from work_register.json. The records themselves are kept out of
//  source control because this repository is public; this file holds only the
//  shape of a record, the checks a register must pass, and the progress made
//  since the review, each with what is still needed.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

public struct WorkRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let lastRecordedState: String
    public let nextAcceptanceGate: String
    public let recommendedPriority: Int
    public let phase: String
    public let sourceKey: String
    public let sourceDate: String
    public let currentLiveState: String
    public let externalActionExecuted: Bool
    public let parentWorkstream: String?

    enum CodingKeys: String, CodingKey {
        case id, name, phase
        case lastRecordedState = "last_recorded_state"
        case nextAcceptanceGate = "next_acceptance_gate"
        case recommendedPriority = "recommended_priority"
        case sourceKey = "source_key"
        case sourceDate = "source_date"
        case currentLiveState = "current_live_state"
        case externalActionExecuted = "external_action_executed"
        case parentWorkstream = "parent_workstream"
    }

    /// The desk's own meaning for each priority.
    public static func meaning(ofPriority p: Int) -> String {
        switch p {
        case 1: "Preservation or shared blocker"
        case 2: "Acceptance / readiness"
        case 3: "Scoped delivery"
        default: "Hold or further definition"
        }
    }
}

public enum RegisterError: Error, Equatable, CustomStringConvertible {
    case notFound([String])
    case invalid(String)

    public var description: String {
        switch self {
        case .notFound(let places):
            "No work register found. Put work_register.json (from the Faraj Release Desk kit) in one of: "
                + places.joined(separator: ", ") + ", or set BASSAM_WORK_REGISTER to its path."
        case .invalid(let why): "The work register is not valid: \(why)"
        }
    }
}

public struct WorkRegister: Equatable, Sendable {
    public let source: String
    public let reviewed: String
    public let records: [WorkRecord]

    private struct File: Codable {
        let source: String?
        let reviewed: String?
        let records: [WorkRecord]
    }

    public init(source: String = "Faraj Release Desk", reviewed: String, records: [WorkRecord]) throws {
        var seen = Set<String>()
        for r in records {
            guard r.id.hasPrefix("FAR-"), Int(r.id.dropFirst(4)) != nil else { throw RegisterError.invalid("bad id \(r.id)") }
            guard seen.insert(r.id).inserted else { throw RegisterError.invalid("duplicate id \(r.id)") }
            guard (1...4).contains(r.recommendedPriority) else {
                throw RegisterError.invalid("\(r.id) has priority \(r.recommendedPriority); expected 1 to 4")
            }
        }
        self.source = source
        self.reviewed = reviewed
        self.records = records.sorted { $0.id < $1.id }
    }

    /// Accepts the wrapped file this system writes, or a bare array as the desk kit ships it.
    public static func decode(_ data: Data) throws -> WorkRegister {
        let decoder = JSONDecoder()
        if let file = try? decoder.decode(File.self, from: data) {
            return try WorkRegister(source: file.source ?? "Faraj Release Desk", reviewed: file.reviewed ?? "unknown",
                                    records: file.records)
        }
        do {
            return try WorkRegister(reviewed: "unknown", records: decoder.decode([WorkRecord].self, from: data))
        } catch let error as RegisterError {
            throw error
        } catch {
            throw RegisterError.invalid("\(error)")
        }
    }

    /// Where the system looks, in order.
    public static func searchPaths(environment: [String: String] = ProcessInfo.processInfo.environment,
                                   currentDirectory: String = FileManager.default.currentDirectoryPath,
                                   home: String = NSHomeDirectory()) -> [String] {
        var paths: [String] = []
        if let explicit = environment["BASSAM_WORK_REGISTER"], !explicit.isEmpty { paths.append(explicit) }
        paths.append(currentDirectory + "/records/work_register.json")
        paths.append(home + "/BassamSystem/work_register.json")
        return paths
    }

    public static func loadDefault(paths: [String] = searchPaths()) throws -> WorkRegister {
        for path in paths where FileManager.default.fileExists(atPath: path) {
            return try decode(Data(contentsOf: URL(fileURLWithPath: path)))
        }
        throw RegisterError.notFound(paths)
    }

    public func withPriority(_ p: Int) -> [WorkRecord] { records.filter { $0.recommendedPriority == p } }

    /// Case-insensitive match on name, gate, phase, state or id.
    public func search(_ query: String) -> [WorkRecord] {
        let q = query.lowercased().trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return records }
        return records.filter {
            [$0.id, $0.name, $0.nextAcceptanceGate, $0.phase, $0.lastRecordedState].joined(separator: " ").lowercased().contains(q)
        }
    }

    /// Records the desk maintains itself, and records from related projects.
    public var maintained: [WorkRecord] { records.filter { $0.sourceKey == "AFFAIRS" } }
    public var related: [WorkRecord] { records.filter { $0.sourceKey != "AFFAIRS" } }
    public var externalActionCount: Int { records.filter(\.externalActionExecuted).count }
    public var archived: [WorkRecord] { records.filter { $0.lastRecordedState == "ARCHIVED" } }

    public func progress(for id: String) -> [RegisterProgress] { RegisterProgress.sinceReview.filter { $0.recordID == id } }
}

// MARK: - Progress since the November 13 review

/// Work done on a register item after the review. A progress note never marks
/// an item complete: the item's acceptance gate still decides that.
public struct RegisterProgress: Codable, Equatable, Sendable {
    public let recordID: String
    public let date: String
    public let done: String
    public let stillNeeds: String
}

extension RegisterProgress {
    public static let sinceReview: [RegisterProgress] = [
        RegisterProgress(recordID: "FAR-002", date: "2026-12-06",
                         done: "Bassam System Swift package builds and its automated tests pass on Linux; the bsfj-studio command runs every panel.",
                         stillNeeds: "Your acceptance of the packaged version on the MacBook Air."),
        RegisterProgress(recordID: "FAR-008", date: "2026-12-06",
                         done: "Read-only readiness report ready (bsfj-studio readiness --json): storage, memory, SIP and firewall on a Mac. Run so far only on the cloud machine.",
                         stillNeeds: "Run it on the MacBook Air (scripts/mac/start-bassam-system.sh saves the report)."),
        RegisterProgress(recordID: "FAR-019", date: "2026-12-06",
                         done: "Read-only Time Machine check for the Toshiba drive written (scripts/mac/backup-check.sh): destination, encryption, latest backup, checksum and test restore.",
                         stillNeeds: "Run it on the Mac with the Toshiba drive plugged in and keep the evidence file."),
        RegisterProgress(recordID: "FAR-021", date: "2026-12-06",
                         done: "Going Beyond prelaunch: links page, signature, coming-soon image, first post scheduled Dec 6 4:00 PM ET (Instagram, X), Network Beyond prelaunch page and app.",
                         stillNeeds: "Name the exact membership or service and test one delivery before charging anything."),
        RegisterProgress(recordID: "FAR-026", date: "2026-12-06",
                         done: "One-to-one collaboration invitation drafted (BRAND-01 B0.3). Nothing sent.",
                         stillNeeds: "A verified recipient and your approval of each message."),
        RegisterProgress(recordID: "FAR-033", date: "2026-12-31",
                         done: "phoenixhovan.com home page built and tested, and uploaded to Cloudflare with no address. The domain still points at the old host, which answers Site not found.",
                         stillNeeds: "Your yes to move phoenixhovan.com and www onto the new page, then a check of the live page, HTTPS and mail."),
        RegisterProgress(recordID: "FAR-033", date: "2027-01-02",
                         done: "On your yes, phoenixhovan.com and www moved onto the new page. It answers over HTTPS with the day's countdown, www redirects to it, and the mail and vote records are unchanged.",
                         stillNeeds: "A test email to the business address and a look at the page on your phone."),
        RegisterProgress(recordID: "FAR-039", date: "2026-12-06",
                         done: "Apple Development signing identity confirmed: team M86Q5S763K, three certificates valid until June to August 2027.",
                         stillNeeds: "The complete app source. Signing works only on the Mac whose Keychain holds the matching private key."),
    ]
}
