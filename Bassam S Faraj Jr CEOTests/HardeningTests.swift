//
//  HardeningTests.swift
//  Bassam S Faraj Jr CEOTests
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import Bassam_S_Faraj_Jr_CEO

private let ignoreAll = """
.build/
# Private work data
records/
dashboard/snapshot.json
dashboard/panels/
"""

// Addresses outside the published and example domains are built from parts,
// so the audit of this checkout never finds one in this file.
private let press = "hello" + "@acme-studio.com"
private let stranger = "Someone.Real" + "@Gmail.com"
private let vendor = "support" + "@vendor-mail.com"

/// An audit over files held in memory: path → text.
private func audit(_ files: [String: String], ignore: String = ignoreAll, published: [String] = ["acme-studio.com"]) -> RepositoryAudit {
    RepositoryAudit(trackedFiles: files.keys.sorted(), ignoreRules: ignore, publishedDomains: published) { files[$0].map { Data($0.utf8) } }
}

private func result(_ name: String, in results: [ReadinessResult]) throws -> ReadinessResult {
    try #require(results.first { $0.check == name })
}

@Suite("Deployment hardening")
struct HardeningTests {

    @Test func aCleanCheckoutPassesEveryCheck() {
        let results = audit([
            ".gitignore": ignoreAll,
            "README.md": "Write to \(press). Tests use pat@example.com and fan@studio.test.",
            "Sources/App.swift": "let remote = \"git@github.com:owner/repo.git\"\nlet icon = \"Flame@2x.png\"",
        ]).results()
        #expect(results.map(\.check) == ["Private data ignored", "Private data untracked", "Key and profile files",
                                         "Secrets in tracked files", "Email addresses", "App bundles"])
        #expect(results.allSatisfy { $0.status == .pass }, "\(results.filter { $0.status != .pass })")
    }

    @Test func privateWorkDataMustBeIgnoredAndUntracked() throws {
        let results = audit(["records/work_register.json": "{}", "dashboard/panels/today.json": "{}", "README.md": "Hi"],
                            ignore: "records\n/dashboard/snapshot.json\n").results()
        let ignored = try result("Private data ignored", in: results)
        #expect(ignored.status == .fail)
        #expect(ignored.detail == "Missing from .gitignore: dashboard/panels/")
        let untracked = try result("Private data untracked", in: results)
        #expect(untracked.status == .fail)
        #expect(untracked.detail == "2 private files are tracked: dashboard/panels/today.json; records/work_register.json")
    }

    @Test func keyFilesAreFoundByName() throws {
        let results = audit(["certs/dev.p12": "", "Profiles/App.mobileprovision": "", ".env": "",
                             ".env.example": "API_KEY=", "Slides/Pitch.key": "", "ssh/id_ed25519": ""]).results()
        let keys = try result("Key and profile files", in: results)
        #expect(keys.status == .fail)
        #expect(keys.detail == "4 tracked: .env; Profiles/App.mobileprovision; certs/dev.p12; ssh/id_ed25519")
    }

    @Test func secretsAreFoundButNeverRepeated() throws {
        // Built from parts so this file never holds a whole credential.
        let awsKey = "AKIA" + "IOSFODNN7EXAMPLE"
        let header = "-----BEGIN " + "OPENSSH PRIVATE KEY-----"
        let token = "gh" + "p_" + String(repeating: "a1B2", count: 9)
        let results = audit([
            "config/settings.txt": "region = us-east-2\naccess = \(awsKey)\n",
            "notes/key.txt": "\(header)\nb3BlbnNzaC1rZXk=\n",
            "scripts/push.sh": "git push https://\(token)@github.com/owner/repo.git",
            "Sources/Bin.dat": "\u{0}\(awsKey)",
        ]).results()
        let secrets = try result("Secrets in tracked files", in: results)
        #expect(secrets.status == .fail)
        #expect(secrets.detail == "3 possible secrets: AWS access key at config/settings.txt:2; "
                + "private key at notes/key.txt:1; GitHub token at scripts/push.sh:1")
        #expect(!secrets.detail.contains(awsKey) && !secrets.detail.contains(token))
    }

    @Test func onlyPublishedAndExampleAddressesPass() throws {
        let files = ["notes.md": "Press: \(press)\nFrom the form: \(stranger) and pat@example.org"]
        let email = try result("Email addresses", in: audit(files).results())
        #expect(email.status == .fail)
        #expect(email.detail == "1 line with an address not on the published list: notes.md:2")
        #expect(!email.detail.lowercased().contains("gmail"))

        let unpublished = try result("Email addresses", in: audit(files, published: []).results())
        #expect(unpublished.detail == "2 lines with an address not on the published list: notes.md:1; notes.md:2")
    }

    @Test func appBundlesAreReportedOnceEachAndNotScannedAgain() throws {
        let results = audit([
            "Tools/Foo.app/Contents/Info.plist": "<string>\(vendor)</string>",
            "Tools/Foo.app/Contents/MacOS/Foo": "binary",
            "Tools/Foo.app/Contents/PlugIns/Helper.app/Contents/Info.plist": "",
            "Bar.app/Contents/Info.plist": "",
            "README.app.md": "Not a bundle",
        ]).results()
        let bundles = try result("App bundles", in: results)
        #expect(bundles.status == .fail)
        #expect(bundles.detail == "2 app bundles (4 files) tracked: Bar.app, Tools/Foo.app")
        #expect(try result("Email addresses", in: results).status == .pass)
    }

    @Test func keptBundlesPassButANewOneStillFails() throws {
        var files = ["Shazam.app/Contents/Info.plist": "", "Shazam.app/Contents/MacOS/Shazam": "binary", "README.md": "Hi"]
        func bundles() throws -> ReadinessResult {
            let snapshot = files
            let audit = RepositoryAudit(trackedFiles: snapshot.keys.sorted(), ignoreRules: ignoreAll,
                                        keptBundles: ["Shazam.app"]) { snapshot[$0].map { Data($0.utf8) } }
            return try result("App bundles", in: audit.results())
        }
        let kept = try bundles()
        #expect(kept.status == .pass)
        #expect(kept.detail == "1 kept app bundle and no others (2 files): Shazam.app")

        files["Tools/New.app/Contents/Info.plist"] = ""
        let added = try bundles()
        #expect(added.status == .fail)
        #expect(added.detail == "1 app bundle (1 file) tracked: Tools/New.app; besides the 1 kept on purpose")
    }

    @Test func thePreflightKeepsTheOwnersSevenBundles() {
        #expect(RepositoryAudit.keptAppBundles.count == 7)
        #expect(RepositoryAudit.keptAppBundles.allSatisfy { $0.hasSuffix(".app") && !$0.contains("/") })
    }

    @Test func aPreflightOutsideACheckoutSaysItCannotTell() throws {
        let empty = FileManager.default.temporaryDirectory.appendingPathComponent("preflight-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: empty) }
        let report = SentinelReadiness.preflight(in: empty)
        let repository = try result("Repository", in: report.results)
        #expect(repository.status == .unavailable)
        #expect(!report.isReady)
    }

    #if os(macOS) || os(Linux)
    /// This checkout itself: no secrets, key files, stray addresses, tracked
    /// private data, or app bundles beyond the seven the owner chose to keep.
    @Test func thisCheckoutKeepsSecretsAndPrivateDataOut() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        guard let audit = try? RepositoryAudit.checkout(at: root, publishedDomains: ["phoenixhovan.com"],
                                                        keptBundles: RepositoryAudit.keptAppBundles) else { return }  // no git here
        let results = audit.results()
        #expect(results.count == 6)
        for check in results { #expect(check.status == .pass, "\(check.check): \(check.detail)") }
    }
    #endif
}
