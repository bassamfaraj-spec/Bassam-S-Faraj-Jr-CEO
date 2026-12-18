//
//  Hardening.swift
//  Bassam S Faraj Jr CEO
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//
//  The fifth Studio launch blocker in BSFJ-STUDIO-P0-AUDIT.md: the automated
//  half of the environment hardening checklist in DEPLOYMENT-RUNBOOK.md.
//  RepositoryAudit reads the files a checkout tracks and reports, in the
//  readiness format, whether private work data stays out of git and whether a
//  tracked file holds a secret, a signing key or profile, an email address
//  nobody chose to publish, or an app bundle nobody chose to keep. A finding
//  names the file and line, never the secret or the address. The checks only a person can make,
//  such as two-step sign-in, screen lock and the repository's visibility, stay
//  in the runbook.
//

import Foundation

public struct RepositoryAudit: Sendable {
    /// Private work data that must stay out of git.
    public static let privatePaths = ["records/", "dashboard/snapshot.json", "dashboard/panels/"]

    /// The third-party app bundles the owner chose to keep in git (December 15,
    /// 2026, pull request #7). The preflight accepts exactly these; any other
    /// tracked app bundle still fails.
    public static let keptAppBundles = ["AlignmentForXcode.app", "DetailsPro.app", "DevTools for Xcode.app", "Developer.app",
                                        "Games.app", "Shazam.app", "Swiftify for Xcode.app"]

    /// Domains reserved for examples and tests (RFC 2606 and RFC 6761).
    public static let reservedDomains: Set<String> = ["example.com", "example.org", "example.net"]
    public static let reservedSuffixes = [".example", ".test", ".invalid", ".localhost"]

    /// Files whose name alone says they hold a key, a signing identity, a profile or passwords.
    static let keyExtensions: Set<String> = ["p12", "pfx", "mobileprovision", "provisionprofile",
                                             "keychain", "keychain-db", "jks", "keystore"]
    static let keyNames: Set<String> = ["id_rsa", "id_dsa", "id_ecdsa", "id_ed25519", ".env", ".netrc"]

    /// Credentials with a recognisable shape. Only the kind and place are reported.
    static let secretPatterns: [(kind: String, pattern: String)] = [
        ("private key", #"-----BEGIN (?:[A-Z]+ )*PRIVATE KEY-----"#),
        ("AWS access key", #"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b"#),
        ("GitHub token", #"\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{40,})"#),
        ("Slack token", #"\bxox[abposr]-[A-Za-z0-9-]{10,}"#),
        ("Stripe live key", #"\b[rs]k_live_[A-Za-z0-9]{16,}"#),
        ("Google API key", #"\bAIza[0-9A-Za-z_-]{35}"#),
        ("Anthropic API key", #"\bsk-ant-[A-Za-z0-9_-]{20,}"#),
        ("OpenAI API key", #"\bsk-proj-[A-Za-z0-9_-]{20,}"#),
    ]

    static let emailPattern = #"[A-Za-z0-9._%+-]+@((?:[A-Za-z0-9-]+\.)+[A-Za-z]{2,})"#
    /// The last part of names such as icon@2x.png, which look like addresses but are files.
    static let fileSuffixes: Set<String> = ["png", "jpg", "jpeg", "gif", "svg", "pdf", "heic", "webp", "mp4", "mov"]
    static let largestScannedFile = 2_000_000
    static let shownLocations = 5

    public let trackedFiles: [String]
    public let ignoreRules: String
    public let publishedDomains: Set<String>
    public let keptBundles: Set<String>
    let read: @Sendable (String) -> Data?

    /// - Parameters:
    ///   - trackedFiles: paths relative to the checkout, as `git ls-files` lists them.
    ///   - ignoreRules: the text of the checkout's .gitignore.
    ///   - publishedDomains: domains whose addresses are published on purpose.
    ///   - keptBundles: app bundles kept in git on purpose, as paths such as Tools/Foo.app.
    ///   - read: the contents of a tracked file, or nil when it can't be read.
    public init(trackedFiles: [String], ignoreRules: String, publishedDomains: [String] = [], keptBundles: [String] = [],
                read: @escaping @Sendable (String) -> Data?) {
        self.trackedFiles = trackedFiles
        self.ignoreRules = ignoreRules
        self.publishedDomains = Set(publishedDomains.map { $0.lowercased() })
        self.keptBundles = Set(keptBundles)
        self.read = read
    }

    /// One result per check, in a fixed order.
    public func results() -> [ReadinessResult] {
        let bundles = appBundles()
        let scanned = trackedFiles.filter { Self.bundle(of: $0) == nil }.compactMap { path in text(at: path).map { (path, $0) } }
        return [ignoredCheck(), untrackedCheck(), keyFileCheck(), secretCheck(scanned), emailCheck(scanned), bundleCheck(bundles)]
    }

    // MARK: Checks

    func ignoredCheck() -> ReadinessResult {
        let rules = Set(ignoreRules.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) })
        let missing = Self.privatePaths.filter { path in
            let bare = path.hasSuffix("/") ? String(path.dropLast()) : path
            return rules.isDisjoint(with: [path, "/" + path, bare, "/" + bare])
        }
        return missing.isEmpty
            ? ReadinessResult(check: "Private data ignored", status: .pass,
                              detail: "\(Self.list(Self.privatePaths)) are in .gitignore")
            : ReadinessResult(check: "Private data ignored", status: .fail,
                              detail: "Missing from .gitignore: \(missing.joined(separator: ", "))")
    }

    func untrackedCheck() -> ReadinessResult {
        let tracked = trackedFiles.filter { path in
            Self.privatePaths.contains { $0.hasSuffix("/") ? path.hasPrefix($0) : path == $0 }
        }
        return tracked.isEmpty
            ? ReadinessResult(check: "Private data untracked", status: .pass, detail: "No private work file is tracked")
            : ReadinessResult(check: "Private data untracked", status: .fail,
                              detail: "\(tracked.count) private file\(tracked.count == 1 ? " is" : "s are") tracked: \(Self.sample(tracked))")
    }

    func keyFileCheck() -> ReadinessResult {
        let found = trackedFiles.filter { path in
            let name = (path as NSString).lastPathComponent
            let suffix = (name as NSString).pathExtension.lowercased()
            let envFile = name.hasPrefix(".env.") && !["example", "sample", "template"].contains(suffix)
            return Self.keyExtensions.contains(suffix) || Self.keyNames.contains(name) || envFile
        }
        return found.isEmpty
            ? ReadinessResult(check: "Key and profile files", status: .pass,
                              detail: "None of the \(trackedFiles.count) tracked files is a key, signing identity, profile or password file")
            : ReadinessResult(check: "Key and profile files", status: .fail,
                              detail: "\(found.count) tracked: \(Self.sample(found))")
    }

    func secretCheck(_ files: [(path: String, text: String)]) -> ReadinessResult {
        let patterns = Self.secretPatterns.compactMap { item in
            (try? NSRegularExpression(pattern: item.pattern)).map { (item.kind, $0) }
        }
        var found: [String] = []
        for file in files {
            for (number, line) in Self.lines(of: file.text) {
                let range = NSRange(line.startIndex..., in: line)
                for (kind, regex) in patterns where regex.firstMatch(in: line, range: range) != nil {
                    found.append("\(kind) at \(file.path):\(number)")
                }
            }
        }
        return found.isEmpty
            ? ReadinessResult(check: "Secrets in tracked files", status: .pass, detail: "None found in \(files.count) text files")
            : ReadinessResult(check: "Secrets in tracked files", status: .fail,
                              detail: "\(found.count) possible secret\(found.count == 1 ? "" : "s"): \(Self.sample(found))")
    }

    func emailCheck(_ files: [(path: String, text: String)]) -> ReadinessResult {
        guard let regex = try? NSRegularExpression(pattern: Self.emailPattern) else {
            return ReadinessResult(check: "Email addresses", status: .unavailable, detail: "The address pattern did not compile")
        }
        var found: [String] = []
        for file in files {
            for (number, line) in Self.lines(of: file.text) {
                let range = NSRange(line.startIndex..., in: line)
                let stray = regex.matches(in: line, range: range).contains { match in
                    guard let whole = Range(match.range, in: line), let domain = Range(match.range(at: 1), in: line) else { return false }
                    return !isAllowed(address: String(line[whole]), domain: String(line[domain]))
                }
                if stray { found.append("\(file.path):\(number)") }
            }
        }
        return found.isEmpty
            ? ReadinessResult(check: "Email addresses", status: .pass,
                              detail: "Only published and example addresses in \(files.count) text files")
            : ReadinessResult(check: "Email addresses", status: .fail,
                              detail: "\(found.count) line\(found.count == 1 ? "" : "s") with an address not on the published list: \(Self.sample(found))")
    }

    func bundleCheck(_ bundles: [(name: String, files: Int)]) -> ReadinessResult {
        guard !bundles.isEmpty else {
            return ReadinessResult(check: "App bundles", status: .pass, detail: "No app bundle is tracked")
        }
        let unexpected = bundles.filter { !keptBundles.contains($0.name) }
        let kept = bundles.count - unexpected.count
        guard unexpected.isEmpty else {
            let files = unexpected.reduce(0) { $0 + $1.files }
            return ReadinessResult(check: "App bundles", status: .fail,
                                   detail: "\(unexpected.count) app bundle\(unexpected.count == 1 ? "" : "s") (\(Self.files(files))) tracked: "
                                       + unexpected.map(\.name).joined(separator: ", ")
                                       + (kept == 0 ? "" : "; besides the \(kept) kept on purpose"))
        }
        let files = bundles.reduce(0) { $0 + $1.files }
        return ReadinessResult(check: "App bundles", status: .pass,
                               detail: "\(kept) kept app bundle\(kept == 1 ? "" : "s") and no others (\(Self.files(files))): "
                                   + bundles.map(\.name).joined(separator: ", "))
    }

    // MARK: Helpers

    func isAllowed(address: String, domain: String) -> Bool {
        let domain = domain.lowercased()
        let local = address.split(separator: "@").first.map { $0.lowercased() } ?? ""
        if Self.fileSuffixes.contains(domain.split(separator: ".").last.map(String.init) ?? "") { return true }
        if ["git", "noreply", "no-reply"].contains(local) { return true }
        return publishedDomains.contains(domain) || Self.reservedDomains.contains(domain)
            || Self.reservedSuffixes.contains { domain.hasSuffix($0) }
    }

    /// Tracked app bundles, outermost first, with how many files each holds.
    func appBundles() -> [(name: String, files: Int)] {
        var counts: [String: Int] = [:]
        for path in trackedFiles { if let bundle = Self.bundle(of: path) { counts[bundle, default: 0] += 1 } }
        return counts.keys.sorted().map { ($0, counts[$0]!) }
    }

    /// The outermost app bundle a path sits in, such as Tools/Foo.app.
    static func bundle(of path: String) -> String? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard let index = parts.dropLast().firstIndex(where: { $0.hasSuffix(".app") }) else { return nil }
        return parts[...index].joined(separator: "/")
    }

    /// The file's text, or nil for a file that is binary, too large or unreadable.
    func text(at path: String) -> String? {
        guard let data = read(path), data.count <= Self.largestScannedFile, !data.prefix(8000).contains(0) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    static func lines(of text: String) -> [(Int, String)] {
        text.split(separator: "\n", omittingEmptySubsequences: false).enumerated().map { ($0.offset + 1, String($0.element)) }
    }

    static func files(_ count: Int) -> String {
        "\(count) file\(count == 1 ? "" : "s")"
    }

    static func sample(_ items: [String]) -> String {
        items.prefix(shownLocations).joined(separator: "; ") + (items.count > shownLocations ? "; and \(items.count - shownLocations) more" : "")
    }

    static func list(_ items: [String]) -> String {
        items.count < 2 ? items.joined() : items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
}

public enum RepositoryAuditError: Error, Equatable, CustomStringConvertible {
    case notACheckout(String)

    public var description: String {
        switch self { case .notACheckout(let detail): "Not a git checkout: \(detail)" }
    }
}

public extension RepositoryAudit {
    /// The audit's results for the git checkout at `directory`, or one
    /// `unavailable` result when git can't list it.
    static func results(forCheckoutAt directory: URL, publishedDomains: [String] = [],
                        keptBundles: [String] = []) -> [ReadinessResult] {
        #if os(macOS) || os(Linux)
        do {
            return try checkout(at: directory, publishedDomains: publishedDomains, keptBundles: keptBundles).results()
        } catch {
            return [ReadinessResult(check: "Repository", status: .unavailable, detail: "\(error)")]
        }
        #else
        return [ReadinessResult(check: "Repository", status: .unavailable, detail: "git cannot run on this platform")]
        #endif
    }

    #if os(macOS) || os(Linux)
    /// Finds the top of the checkout that holds `directory`, lists its tracked
    /// files with `git ls-files` and reads them from disk.
    static func checkout(at directory: URL, publishedDomains: [String] = [], keptBundles: [String] = []) throws -> RepositoryAudit {
        let top = String(decoding: try git(["rev-parse", "--show-toplevel"], in: directory), as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let root = URL(fileURLWithPath: top, isDirectory: true)
        let files = try git(["ls-files", "-z"], in: root).split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
        let rules = (try? String(contentsOf: root.appendingPathComponent(".gitignore"), encoding: .utf8)) ?? ""
        return RepositoryAudit(trackedFiles: files, ignoreRules: rules, publishedDomains: publishedDomains,
                               keptBundles: keptBundles) { path in
            let url = root.appendingPathComponent(path)
            guard let size = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber,
                  size.intValue <= largestScannedFile else { return nil }
            return try? Data(contentsOf: url)
        }
    }

    private static func git(_ arguments: [String], in directory: URL) throws -> Data {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "-C", directory.path] + arguments
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { throw RepositoryAuditError.notACheckout("git could not start (\(error))") }
        let data = output.fileHandleForReading.readDataToEndOfFile()   // read before waiting: a long list can fill the pipe
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw RepositoryAuditError.notACheckout("git \(arguments[0]) ended with status \(process.terminationStatus) in \(directory.path)")
        }
        return data
    }
    #endif
}

public extension SentinelReadiness {
    /// The deployment preflight: this machine's probes, then the audit of the
    /// checkout at `directory`. The app bundles the owner chose to keep pass.
    static func preflight(in directory: URL, publishedDomains: [String] = [],
                          keptBundles: [String] = RepositoryAudit.keptAppBundles, at now: Date = Date()) -> ReadinessReport {
        ReadinessReport(host: ProcessInfo.processInfo.hostName, generatedAt: now,
                        results: standardProbes.map { $0.run() }
                            + RepositoryAudit.results(forCheckoutAt: directory, publishedDomains: publishedDomains,
                                                      keptBundles: keptBundles))
    }
}
