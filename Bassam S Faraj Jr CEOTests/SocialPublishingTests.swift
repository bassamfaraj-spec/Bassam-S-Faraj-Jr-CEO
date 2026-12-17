//
//  SocialPublishingTests.swift
//  Bassam S Faraj Jr CEOTests
//
//  (c) 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import Bassam_S_Faraj_Jr_CEO

private let t0 = Date(timeIntervalSince1970: 1_797_000_000)
private let hour: TimeInterval = 3_600
private let owner = StudioMember(name: "Bassam S Faraj Jr", role: .owner)
private let exec = StudioMember(name: "Chief of Staff", role: .executive)
private let agent = StudioMember(name: "Social Agent", role: .assistant)
private let viewer = StudioMember(name: "Observer", role: .viewer)
private let ig = SocialTarget(.instagram, "bassamanova")
private let threads = SocialTarget(.threads, "@bassamanova")
private let x = SocialTarget(.x, "Bassam_AnovA")
private let reel = SocialMedia(kind: .video, reference: "branding/media/whats-next-reel.mp4", seconds: 17.9)
/// BRAND-01 and OH-01 hold the owner's publishing approvals (#8 and #9).
private let portfolio = StudioPortfolio.current

/// The Instagram caption of the What's coming next Reel, Dec 16, 2026.
private let reelCaption = """
Something is coming 3.26.27.
The Eotheverse presents The Network Beyond, from The Brand of Bassam — six orbits, one place, and you choose which opens first.
I'll show you the work every week until launch.
#TheNetworkBeyond #ComingSoon
"""

/// The same Reel's caption for Threads and X.
private let reelCaptionThreadsX = """
3.26.27: something is coming.
The Eotheverse presents The Network Beyond, from The Brand of Bassam. Six orbits in one place, and you pick which opens first.
Every week until launch, I'll show you the work.
#TheNetworkBeyond #ComingSoon
"""

private func content(_ caption: String = reelCaption, to targets: [SocialTarget] = [ig, threads, x],
                     media: [SocialMedia] = [reel], at time: Date? = nil,
                     evidence: [ClaimKind: String] = [:]) -> PostContent {
    PostContent(caption: caption, media: media, targets: targets, scheduledFor: time, evidence: evidence)
}

/// A desk holding one approved BRAND-01 post, "P1".
private func approvedDesk(_ content: PostContent = content(), project: String = "BRAND-01",
                          at time: Date = t0) throws -> SocialDesk {
    var desk = SocialDesk()
    try desk.draft(id: "P1", project: project, content: content, by: agent, at: time)
    try desk.submit("P1", by: agent, at: time)
    try desk.approve("P1", by: owner, at: time)
    return desk
}

/// Records each ticket and answers as told.
private actor FakeAdapter: SocialAdapter {
    private(set) var sent: [PublishTicket] = []
    private let answer: Result<PublishOutcome, SocialAdapterError>

    init(_ answer: Result<PublishOutcome, SocialAdapterError>) { self.answer = answer }

    nonisolated func supports(_ platform: SocialPlatform) -> Bool { true }

    func publish(_ ticket: PublishTicket) async throws -> PublishOutcome {
        sent.append(ticket)
        return try answer.get()
    }
}

@Suite struct SocialPublishingTests {
    @Test func aPostWaitsForTheSignedInOwnerToApproveThatExactPost() throws {
        var desk = SocialDesk()
        try desk.draft(id: "P1", project: "BRAND-01", content: content(), by: agent, at: t0)
        #expect(throws: WorkflowError.self) { try desk.release("P1", to: ig, in: portfolio, by: agent, at: t0) }
        try desk.submit("P1", by: agent, at: t0)
        #expect(desk.awaitingOwner.map(\.id) == ["P1"])
        #expect(throws: WorkflowError.self) { try desk.approve("P1", by: exec, at: t0) }
        #expect(!desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)

        var directory = OperatorDirectory()
        try directory.enroll(owner, passphrase: "orbit-ember-26-launch", iterations: 1_000, at: t0)
        let session = try directory.signIn(owner.name, passphrase: "orbit-ember-26-launch", at: t0)
        #expect(throws: OperatorAuthError.self) {
            try desk.approve("P1", session: session, in: directory, at: t0 + 9 * hour)  // the session has expired
        }
        try desk.approve("P1", session: session, in: directory, at: t0)
        #expect(desk.post("P1")?.approvedBy == owner)
        #expect(desk.awaitingOwner.isEmpty)
        #expect(desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
        #expect(!desk.mayRelease("P1", to: SocialTarget(.facebook, "classybassy"), in: portfolio, at: t0).isAllowed)
    }

    @Test func anyChangeAfterApprovalNeedsTheOwnerAgain() throws {
        var desk = try approvedDesk()
        try desk.revise("P1", to: content(reelCaption + " Tell me which orbit you want first."), by: agent, at: t0)
        #expect(desk.post("P1")?.review == .draft)
        #expect(desk.post("P1")?.approvedBy == nil)
        #expect(!desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
        try desk.submit("P1", by: agent, at: t0)
        try desk.approve("P1", by: owner, at: t0)
        #expect(desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
    }

    @Test func aProjectWithoutTheOwnersPublishingApprovalCannotPost() throws {
        let music = try approvedDesk(project: "MUS-01")
        #expect(!music.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
        let brand = try approvedDesk()
        #expect(!brand.mayRelease("P1", to: ig, in: .carryover, at: t0).isAllowed)  // #8 not yet granted there
        #expect(brand.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
    }

    @Test func platformLimitsAreCheckedBeforeSubmitting() throws {
        let desk = SocialDesk()
        let long = String(repeating: "a", count: 281)
        #expect(desk.problems(with: content(long, to: [threads])).isEmpty)
        #expect(desk.problems(with: content(long, to: [x])) == ["Too long for x: 281 of 280 characters."])
        #expect(PlatformRules.length(of: "See https://example.com/" + String(repeating: "p", count: 100), on: .x) == 4 + 23)
        #expect(PlatformRules.length(of: "日本 3.26.27 — soon", on: .x) == 4 + 1 + 7 + 1 + 1 + 1 + 4)
        #expect(desk.problems(with: content("Coming 3.26.27", to: [ig], media: [])) == ["instagram needs a photo or video."])
        let tags = (1...31).map { "#tag\($0)" }.joined(separator: " ")
        #expect(desk.problems(with: content(tags, to: [ig])) == ["Too many hashtags for instagram: at most 30."])
        let longVideo = SocialMedia(kind: .video, reference: "cut.mp4", seconds: 150)
        #expect(desk.problems(with: content(to: [x], media: [longVideo])) == ["The video runs 150 s; x takes up to 140 s."])
        #expect(!desk.problems(with: content(to: [])).isEmpty)
        #expect(!desk.problems(with: content(to: [x, SocialTarget(.x, "@bassam_anova")])).isEmpty)

        var drafts = SocialDesk()
        try drafts.draft(id: "P2", project: "BRAND-01", content: content(long, to: [x]), by: agent, at: t0)
        #expect(throws: WorkflowError.self) { try drafts.submit("P2", by: agent, at: t0) }
    }

    @Test func theStudiosOwnCaptionsPassEveryCheck() {
        let desk = SocialDesk(publicContacts: ["business@phoenixhovan.com"])
        #expect(desk.problems(with: content(reelCaption)).isEmpty)
        #expect(desk.problems(with: content(reelCaptionThreadsX, to: [threads, x])).isEmpty)
        #expect(PlatformRules.length(of: reelCaptionThreadsX, on: .x) == 235)
        let linkedIn = """
        I'm launching Bassam Going Beyond on March 26, 2027 — a home for the work I'm doing across business, technology, music and media.
        Between now and then I'll share progress as it's verified, not before.
        For collaborations and business inquiries: business@phoenixhovan.com
        """
        #expect(desk.problems(with: content(linkedIn, to: [SocialTarget(.linkedIn, "bassam-s-faraj-jr")], media: [])).isEmpty)
    }

    @Test func claimsNeedEvidenceBeforeSubmitting() throws {
        let claim = "Now hiring in Columbus, in partnership with the State of Ohio and funded by a state grant."
        #expect(ClaimCheck.claims(in: claim) == [.governmentEndorsement, .partnership, .funding, .vacancies])
        #expect(ClaimCheck.claims(in: reelCaption).isEmpty)
        #expect(ClaimCheck.claims(in: "A fundamental idea, granted to no one.").isEmpty)

        var desk = SocialDesk()
        try desk.draft(id: "P1", project: "OH-01", content: content(claim, to: [threads], media: []), by: agent, at: t0)
        #expect(desk.problems(with: desk.post("P1")!.content).count == 4)
        #expect(throws: WorkflowError.self) { try desk.submit("P1", by: agent, at: t0) }

        let evidence: [ClaimKind: String] = [.governmentEndorsement: "Agency letter OH-01-E1", .partnership: "Signed MOU OH-01-E2",
                                             .funding: "Award letter OH-01-E3", .vacancies: "Employer posting OH-01-E4"]
        try desk.revise("P1", to: content(claim, to: [threads], media: [], evidence: evidence), by: agent, at: t0)
        try desk.submit("P1", by: agent, at: t0)
        #expect(desk.post("P1")?.review == .awaitingOwner)
    }

    @Test func personalDataStaysOutOfCaptions() {
        let desk = SocialDesk(publicContacts: ["business@example.com"])
        #expect(desk.problems(with: content("Call 614-555-0123 to talk.", to: [threads])) == ["Remove the phone number from the caption."])
        #expect(desk.problems(with: content("Write to business@example.com.", to: [threads])).isEmpty)
        #expect(desk.problems(with: content("Write to pat@example.org.", to: [threads])) == ["Remove the email address from the caption."])
    }

    @Test func eachAccountGetsAPostOnceAndTheSameWordsAtMostOnceADay() async throws {
        var desk = try approvedDesk()
        let adapter = FakeAdapter(.success(.published(url: "https://www.instagram.com/reel/TEST/")))
        let receipt = try await desk.publish("P1", to: ig, through: adapter, in: portfolio, by: agent, at: t0)
        #expect(receipt.outcome == .published(url: "https://www.instagram.com/reel/TEST/"))
        #expect(await adapter.sent.map(\.caption) == [reelCaption])
        #expect(throws: WorkflowError.self) { try desk.release("P1", to: ig, in: portfolio, by: agent, at: t0 + hour) }

        // The same words and media drafted again for the same account, an hour later.
        try desk.draft(id: "P2", project: "BRAND-01", content: content(to: [ig, threads]), by: agent, at: t0 + hour)
        try desk.submit("P2", by: agent, at: t0 + hour)
        try desk.approve("P2", by: owner, at: t0 + hour)
        #expect(!desk.mayRelease("P2", to: ig, in: portfolio, at: t0 + hour).isAllowed)
        #expect(desk.mayRelease("P2", to: threads, in: portfolio, at: t0 + hour).isAllowed)

        // A day later the repeat window has passed.
        try desk.draft(id: "P3", project: "BRAND-01", content: content(to: [ig]), by: agent, at: t0 + 25 * hour)
        try desk.submit("P3", by: agent, at: t0 + 25 * hour)
        try desk.approve("P3", by: owner, at: t0 + 25 * hour)
        #expect(desk.mayRelease("P3", to: ig, in: portfolio, at: t0 + 25 * hour).isAllowed)
    }

    @Test func anUnknownOutcomeBlocksRetriesUntilSomeoneChecks() async throws {
        var desk = try approvedDesk()
        let timeout = FakeAdapter(.failure(.unknownOutcome("the connection dropped")))
        await #expect(throws: SocialAdapterError.self) {
            try await desk.publish("P1", to: ig, through: timeout, in: portfolio, by: agent, at: t0)
        }
        #expect(desk.post("P1")?.unsettled == [ig])
        #expect(!desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
        #expect(throws: WorkflowError.self) { try desk.settle("P1", target: ig, liveAt: nil, by: agent, at: t0) }
        try desk.settle("P1", target: ig, liveAt: nil, by: exec, at: t0)
        #expect(desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)

        let refused = FakeAdapter(.failure(.rejected("the video is too long")))
        await #expect(throws: SocialAdapterError.self) {
            try await desk.publish("P1", to: x, through: refused, in: portfolio, by: agent, at: t0)
        }
        #expect(desk.post("P1")?.unsettled.isEmpty == true)
        #expect(desk.mayRelease("P1", to: x, in: portfolio, at: t0).isAllowed)

        _ = try desk.release("P1", to: threads, in: portfolio, by: agent, at: t0)
        try desk.settle("P1", target: threads, liveAt: "https://www.threads.net/@bassamanova/post/TEST", by: owner, at: t0)
        #expect(desk.post("P1")?.receipts.map(\.target) == [threads])
    }

    @Test func anyoneCanHoldAPostAndOnlyTheOwnerApprovesItAgain() throws {
        var desk = try approvedDesk()
        try desk.hold("P1", by: viewer, reason: "Check the date on the last frame", at: t0)
        #expect(desk.post("P1")?.review == .held)
        #expect(!desk.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
        #expect(throws: WorkflowError.self) { try desk.approve("P1", by: agent, at: t0) }
        try desk.approve("P1", by: owner, at: t0 + hour)
        #expect(desk.mayRelease("P1", to: ig, in: portfolio, at: t0 + hour).isAllowed)

        try desk.hold("P1", by: agent, at: t0 + hour)
        try desk.reject("P1", by: exec, note: "Not this week", at: t0 + hour)
        #expect(desk.post("P1")?.review == .rejected)
        #expect(throws: WorkflowError.self) { try desk.approve("P1", by: owner, at: t0 + hour) }
    }

    @Test func approvalsLapseADayAfterTheirTime() throws {
        let now = try approvedDesk()
        #expect(now.mayRelease("P1", to: ig, in: portfolio, at: t0 + 23 * hour).isAllowed)
        #expect(!now.mayRelease("P1", to: ig, in: portfolio, at: t0 + 25 * hour).isAllowed)

        let later = try approvedDesk(content(at: t0 + 48 * hour))
        #expect(later.mayRelease("P1", to: ig, in: portfolio, at: t0).isAllowed)
        #expect(later.mayRelease("P1", to: ig, in: portfolio, at: t0 + 60 * hour).isAllowed)
        #expect(!later.mayRelease("P1", to: ig, in: portfolio, at: t0 + 73 * hour).isAllowed)

        var past = SocialDesk()
        try past.draft(id: "P1", project: "BRAND-01", content: content(at: t0 - hour), by: agent, at: t0)
        #expect(throws: WorkflowError.self) { try past.submit("P1", by: agent, at: t0) }
    }

    @Test func handedOffPostsAreMarkedLiveOnceTheOwnerPostsThem() async throws {
        var desk = try approvedDesk(content(to: [ig]))
        let receipt = try await desk.publish("P1", to: ig, through: HandOffAdapter(), in: portfolio, by: agent, at: t0)
        #expect(receipt.outcome == .handedOff)
        #expect(desk.post("P1")?.isComplete == true)
        try desk.markLive("P1", target: ig, url: "https://www.instagram.com/p/TEST/", by: agent, at: t0 + hour)
        #expect(desk.post("P1")?.receipts.first?.outcome == .published(url: "https://www.instagram.com/p/TEST/"))
        #expect(throws: WorkflowError.self) {
            try desk.revise("P1", to: content("A different caption", to: [ig]), by: agent, at: t0 + hour)
        }
    }

    @Test func theLedgerKeepsCaptionsAndEvidenceOut() async throws {
        let words = "Meet our partners for the Central Ohio pilot."
        let proof = "Signed MOU, private file OH-01-E2"
        var desk = try approvedDesk(content(words, to: [threads], media: [], evidence: [.partnership: proof]), project: "OH-01")
        _ = try await desk.publish("P1", to: threads, through: HandOffAdapter(), in: portfolio, by: agent, at: t0)
        #expect(desk.ledger.verify() == .intact)
        #expect(desk.ledger.history(for: "post-P1").map(\.action)
                == ["post drafted", "post submitted", "post approved", "post released", "post delivered"])
        for entry in desk.ledger.entries {
            #expect(!entry.detail.contains("partners"))
            #expect(!entry.detail.contains("MOU"))
        }
    }
}
