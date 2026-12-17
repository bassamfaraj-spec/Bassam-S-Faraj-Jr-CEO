//
//  ReadinessCheck.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  Sentinel Device Operations readiness check (Storyboard 2). Each probe reads
//  a real value from the machine it runs on. A probe that cannot read its
//  source reports `unavailable` rather than guessing, and an unavailable check
//  never counts as a pass.
//

import Foundation

public enum ReadinessStatus: String, Codable, Sendable {
    case pass
    case fail
    case unavailable
}

public struct ReadinessResult: Codable, Equatable, Sendable {
    public let check: String
    public let status: ReadinessStatus
    public let detail: String

    public init(check: String, status: ReadinessStatus, detail: String) {
        self.check = check
        self.status = status
        self.detail = detail
    }
}

public protocol ReadinessProbe: Sendable {
    var name: String { get }
    func run() -> ReadinessResult
}

public struct ReadinessReport: Codable, Equatable, Sendable {
    public let host: String
    public let generatedAt: Date
    public let results: [ReadinessResult]

    public var isReady: Bool { !results.isEmpty && results.allSatisfy { $0.status == .pass } }

    public func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }
}

public enum SentinelReadiness {
    public static func run(_ probes: [any ReadinessProbe], at now: Date = Date()) -> ReadinessReport {
        ReadinessReport(host: ProcessInfo.processInfo.hostName, generatedAt: now, results: probes.map { $0.run() })
    }

    /// The probes that make sense on the current platform.
    public static var standardProbes: [any ReadinessProbe] {
        var probes: [any ReadinessProbe] = [StorageProbe(path: NSHomeDirectory(), minimumFreeBytes: 10 * 1_000_000_000),
                                            MemoryProbe(minimumBytes: 8 * 1_073_741_824)]
        #if os(macOS)
        probes.append(CommandProbe(name: "System Integrity Protection", executable: "/usr/bin/csrutil",
                                   arguments: ["status"], passWhenOutputContains: "enabled"))
        probes.append(CommandProbe(name: "Application firewall",
                                   executable: "/usr/libexec/ApplicationFirewall/socketfilterfw",
                                   arguments: ["--getglobalstate"], passWhenOutputContains: "enabled"))
        probes.append(CommandProbe(name: "FileVault disk encryption", executable: "/usr/bin/fdesetup",
                                   arguments: ["status"], passWhenOutputContains: "FileVault is On"))
        probes.append(CommandProbe(name: "Gatekeeper", executable: "/usr/sbin/spctl",
                                   arguments: ["--status"], passWhenOutputContains: "assessments enabled"))
        #endif
        return probes
    }
}

/// Free space on the volume holding `path`.
public struct StorageProbe: ReadinessProbe {
    public let name = "Storage"
    public let path: String
    public let minimumFreeBytes: Int64

    public init(path: String, minimumFreeBytes: Int64) {
        self.path = path
        self.minimumFreeBytes = minimumFreeBytes
    }

    public func run() -> ReadinessResult {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: path),
              let free = (attributes[.systemFreeSize] as? NSNumber)?.int64Value else {
            return ReadinessResult(check: name, status: .unavailable, detail: "Could not read volume for \(path)")
        }
        let formatter = ByteCountFormatter()
        let detail = "\(formatter.string(fromByteCount: free)) free (minimum \(formatter.string(fromByteCount: minimumFreeBytes)))"
        return ReadinessResult(check: name, status: free >= minimumFreeBytes ? .pass : .fail, detail: detail)
    }
}

/// Installed physical memory.
public struct MemoryProbe: ReadinessProbe {
    public let name = "Memory"
    public let minimumBytes: UInt64

    public init(minimumBytes: UInt64) { self.minimumBytes = minimumBytes }

    public func run() -> ReadinessResult {
        let installed = ProcessInfo.processInfo.physicalMemory
        let formatter = ByteCountFormatter()
        formatter.countStyle = .memory
        let detail = "\(formatter.string(fromByteCount: Int64(installed))) installed "
            + "(minimum \(formatter.string(fromByteCount: Int64(minimumBytes))))"
        return ReadinessResult(check: name, status: installed >= minimumBytes ? .pass : .fail, detail: detail)
    }
}

/// Runs a system command and passes when its output contains a phrase.
public struct CommandProbe: ReadinessProbe {
    public let name: String
    public let executable: String
    public let arguments: [String]
    public let passWhenOutputContains: String

    public init(name: String, executable: String, arguments: [String], passWhenOutputContains: String) {
        self.name = name
        self.executable = executable
        self.arguments = arguments
        self.passWhenOutputContains = passWhenOutputContains
    }

    public func run() -> ReadinessResult {
        #if os(macOS) || os(Linux)
        guard FileManager.default.isExecutableFile(atPath: executable) else {
            return ReadinessResult(check: name, status: .unavailable, detail: "\(executable) not found")
        }
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return ReadinessResult(check: name, status: .unavailable, detail: "Could not run \(executable): \(error)")
        }
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let passed = output.lowercased().contains(passWhenOutputContains.lowercased())
        return ReadinessResult(check: name, status: passed ? .pass : .fail, detail: output)
        #else
        return ReadinessResult(check: name, status: .unavailable, detail: "Commands cannot run on this platform")
        #endif
    }
}
