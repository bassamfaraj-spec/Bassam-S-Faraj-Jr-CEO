//
//  ModelTests.swift
//  The Network Beyond: tests for the shared model (no UI).
//
//  This file builds in two places: in Xcode against the app (module
//  TheNetworkBeyond) and on Linux against the model alone (NetworkBeyondKit),
//  so the same tests run on a Mac, in Xcode Cloud and in the Linux checks.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
#if canImport(TheNetworkBeyond)
@testable import TheNetworkBeyond
/// The model's own `Trait` has the same name as Swift Testing's `Trait`, so name it through its module.
typealias QuizTrait = TheNetworkBeyond.Trait
#else
@testable import NetworkBeyondKit
typealias QuizTrait = NetworkBeyondKit.Trait
#endif

// A fresh formatter each time: the class is not Sendable, so it can't be a shared global.
private var iso: ISO8601DateFormatter { ISO8601DateFormatter() }

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

// MARK: - Launch and countdown

@Suite("Launch and countdown") struct CountdownTests {
    @Test func launchIsMidnightEasternMarch26() {
        #expect(iso.string(from: Eotheverse.launch) == "2027-03-26T04:00:00Z")
        #expect(Eotheverse.credit == "The Eotheverse presents The Network Beyond, from The Brand of Bassam")
    }

    @Test func countdownPhases() {
        let now = iso.date(from: "2026-12-07T06:30:00Z")!
        let c = Countdown(now: now)
        #expect(c.phase == .prelaunch)
        #expect(c.days == 108)
        #expect(c.headline == "108 days to launch")
        #expect(Countdown(now: Eotheverse.launch.addingTimeInterval(3600)).phase == .launchDay)
        #expect(Countdown(now: Eotheverse.launch.addingTimeInterval(200_000)).phase == .live)
    }

    /// The edges are where off-by-one mistakes hide.
    @Test func countdownBoundaries() {
        let launch = Eotheverse.launch
        let oneSecondBefore = Countdown(now: launch.addingTimeInterval(-1))
        #expect(oneSecondBefore.phase == .prelaunch)
        #expect(oneSecondBefore.days == 0 && oneSecondBefore.hours == 0 && oneSecondBefore.minutes == 0)
        #expect(oneSecondBefore.seconds == 1)

        #expect(Countdown(now: launch).phase == .launchDay)
        #expect(Countdown(now: launch.addingTimeInterval(86_399)).phase == .launchDay)
        #expect(Countdown(now: launch.addingTimeInterval(86_400)).phase == .live)
        #expect(Countdown(now: launch).headline == "Launch day is here")
        #expect(Countdown(now: launch.addingTimeInterval(86_400)).headline == "The Network Beyond is live")
    }

    @Test func countdownPartsAlwaysAddUpToTheSecondsLeft() {
        var seed: UInt64 = 42
        for _ in 0..<2_000 {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let remaining = Int(seed >> 33) % 20_000_000 + 1                 // up to about 231 days
            let c = Countdown(now: Eotheverse.launch.addingTimeInterval(TimeInterval(-remaining)))
            #expect(c.days * 86_400 + c.hours * 3_600 + c.minutes * 60 + c.seconds == remaining)
            #expect(c.hours < 24 && c.minutes < 60 && c.seconds < 60)
            #expect(c.phase == .prelaunch)
        }
    }
}

// MARK: - Warp points

@Suite("Warp levels") struct WarpTests {
    @Test func warpLevels() {
        #expect(WarpLevel.name(for: 0) == "Impulse")
        #expect(WarpLevel.name(for: 50) == "Warp 1")
        #expect(WarpLevel.name(for: 10_000) == "Warp 9")
        #expect(WarpLevel.toNext(30) == 20)
        #expect(WarpLevel.toNext(450) == nil)
    }

    @Test func everyLevelBoundary() {
        let cases: [(points: Int, level: Int)] = [
            (-10, 0), (0, 0), (49, 0), (50, 1), (99, 1), (100, 2), (449, 8), (450, 9), (100_000, 9),
        ]
        for c in cases {
            #expect(WarpLevel.level(for: c.points) == c.level, "points \(c.points)")
        }
        #expect(WarpLevel.toNext(0) == 50)
        #expect(WarpLevel.toNext(49) == 1)
        #expect(WarpLevel.toNext(50) == 50)
        #expect(WarpLevel.toNext(449) == 1)
        #expect(WarpLevel.toNext(-5) == 50)
    }

    @Test func eachActionIsWorthWhatTheFAQSays() {
        #expect(PrelaunchAction.dailyCheckIn.points == 5)
        #expect(PrelaunchAction.vote.points == 10)
        #expect(PrelaunchAction.share.points == 15)
        #expect(PrelaunchAction.invite.points == 20)
        #expect(PrelaunchAction.quiz.points == 25)
        #expect(PrelaunchAction.joinWaitlist.points == 50)
    }
}

// MARK: - One fan's progress

@Suite("Fan progress") struct FanProgressTests {
    @Test func fanEarnsPointsOncePerAction() throws {
        var fan = FanProgress()
        let day = iso.date(from: "2026-12-07T15:00:00Z")!
        try fan.checkIn(on: day, calendar: utc)
        #expect(throws: PrelaunchError.self) { try fan.checkIn(on: day, calendar: utc) }
        try fan.vote(for: "echo-frequency")
        try fan.vote(for: "metasphere")                          // changing a vote is free
        #expect(fan.votedOrbit == "metasphere")
        #expect(throws: PrelaunchError.unknownOrbit("ohio")) { try fan.vote(for: "ohio") }
        for _ in 0..<5 { fan.recordShare() }                     // only the first three score
        #expect(fan.points == 5 + 10 + 45)
        #expect(fan.shares == 5)
    }

    @Test func checkInsOnDifferentDaysEachScore() throws {
        var fan = FanProgress()
        for day in ["2026-12-07T15:00:00Z", "2026-12-08T15:00:00Z", "2026-12-09T15:00:00Z"] {
            try fan.checkIn(on: iso.date(from: day)!, calendar: utc)
        }
        #expect(fan.points == 15)
        #expect(fan.checkIns == ["2026-12-07", "2026-12-08", "2026-12-09"])
    }

    @Test func aFailedActionAwardsNothing() {
        var fan = FanProgress()
        _ = try? fan.joinWaitlist(email: "nope", consent: true)
        _ = try? fan.vote(for: "nowhere")
        _ = try? fan.completeQuiz([])
        #expect(fan.points == 0)
        #expect(fan.history.isEmpty)
    }

    @Test func pointsNeverGoDownAndHistoryMatches() throws {
        var fan = FanProgress()
        var last = 0
        try fan.checkIn(on: iso.date(from: "2026-12-07T15:00:00Z")!, calendar: utc)
        try fan.vote(for: "novalatch")
        _ = try fan.completeQuiz([.invent, .invent, .build])
        fan.recordShare()
        try fan.joinWaitlist(email: "fan@example.com", consent: true)
        for line in fan.history {
            #expect(line.hasPrefix("+"))
            last += Int(line.dropFirst().prefix { $0.isNumber }) ?? 0
        }
        #expect(last == fan.points)
        #expect(fan.points == 5 + 10 + 25 + 15 + 50)
    }

    @Test func quizAndVoteAreWorthPointsOnlyTheFirstTime() throws {
        var fan = FanProgress()
        _ = try fan.completeQuiz([.sound, .sound, .sound])
        _ = try fan.completeQuiz([.build, .build, .build])
        #expect(fan.points == 25)
        #expect(fan.quizOrbit == "studio-os")                   // the retake still updates the result
    }

    @Test func progressSurvivesSaving() throws {
        var fan = FanProgress()
        try fan.vote(for: "novalatch")
        try fan.joinWaitlist(email: "fan@example.com", consent: true)
        let back = try JSONDecoder().decode(FanProgress.self, from: JSONEncoder().encode(fan))
        #expect(back == fan)
    }

    /// Testers keep their progress when they install a newer build. If a change to FanProgress
    /// can no longer read what version 0.9 saved, this test fails before the build ships.
    @Test func progressSavedByVersion09StillLoads() throws {
        let saved = """
        {"points":15,"votedOrbit":"novalatch","checkIns":["2026-12-07"],"shares":0,
         "history":["+5 daily check-in","+10 voted"],"someFutureKey":true}
        """
        let fan = try JSONDecoder().decode(FanProgress.self, from: Data(saved.utf8))
        #expect(fan.points == 15)
        #expect(fan.votedOrbit == "novalatch")
        #expect(fan.quizOrbit == nil)
        #expect(fan.checkIns == ["2026-12-07"])
        #expect(fan.waitlistEmail == nil)
        #expect(fan.history.count == 2)
    }
}

// MARK: - Waitlist

@Suite("Waitlist") struct WaitlistTests {
    @Test func waitlistNeedsConsentAndAValidEmail() throws {
        var fan = FanProgress()
        #expect(throws: PrelaunchError.consentRequired) { try fan.joinWaitlist(email: "a@b.co", consent: false) }
        #expect(throws: PrelaunchError.invalidEmail) { try fan.joinWaitlist(email: "not-an-email", consent: true) }
        try fan.joinWaitlist(email: " Fan@Example.com ", consent: true)
        #expect(fan.waitlistEmail == "fan@example.com")
        #expect(fan.points == 50)
    }

    @Test func consentIsCheckedBeforeTheEmail() {
        var fan = FanProgress()
        #expect(throws: PrelaunchError.consentRequired) { try fan.joinWaitlist(email: "garbage", consent: false) }
        #expect(fan.waitlistEmail == nil)
    }

    @Test func joiningTwiceScoresOnce() throws {
        var fan = FanProgress()
        try fan.joinWaitlist(email: "fan@example.com", consent: true)
        #expect(throws: PrelaunchError.alreadyDone("on the waitlist")) {
            try fan.joinWaitlist(email: "other@example.com", consent: true)
        }
        #expect(fan.waitlistEmail == "fan@example.com")
        #expect(fan.points == 50)
    }

    @Test func surroundingWhitespaceIsTrimmed() throws {
        var fan = FanProgress()
        try fan.joinWaitlist(email: "  fan@example.com\n", consent: true)
        #expect(fan.waitlistEmail == "fan@example.com")
    }

    @Test func plausibleAddressesAreAccepted() {
        for address in ["a@b.co", "first.last@sub.example.com", "A@B.CO", "a+tag@x.io", "x@y.z.w"] {
            #expect(FanProgress.looksLikeEmail(address), "\(address) should be accepted")
        }
    }

    @Test func malformedAddressesAreRefused() {
        let bad = ["", "a", "a@", "@b.co", "a@b", "a@b.", "a@.co", "a@@b.co", "a@b@c.co",
                   "a b@c.co", "a@b c.co", "a@b..co", "a@b.co\nx", "\t@x.co"]
        for address in bad {
            #expect(!FanProgress.looksLikeEmail(address), "\(address.debugDescription) should be refused")
        }
    }
}

// MARK: - Orbits and quiz

@Suite("Orbits and quiz") struct OrbitTests {
    @Test func orbitsAreRealProjectsAndOhioIsNotListed() {
        #expect(Set(Orbit.all.map(\.projectCode)) == ["BRAND-01", "MUS-01", "TV-01", "INV-01", "APP-01"])
        #expect(Set(Orbit.all.map(\.id)).count == Orbit.all.count)
        #expect(!Orbit.all.contains { $0.projectCode.hasPrefix("OH") || $0.id.contains("ohio") })
    }

    @Test func everyOrbitIsWellFormed() {
        for orbit in Orbit.all {
            #expect(orbit.colorHex.count == 7 && orbit.colorHex.hasPrefix("#"), "\(orbit.id) color")
            #expect(UInt32(orbit.colorHex.dropFirst(), radix: 16) != nil, "\(orbit.id) color digits")
            #expect(!orbit.symbol.isEmpty && !orbit.tagline.isEmpty && !orbit.status.isEmpty, "\(orbit.id) text")
            #expect(Orbit.named(orbit.id) == orbit)
        }
        #expect(Orbit.named("nowhere") == nil)
    }

    @Test func everyTraitHasExactlyOneOrbit() {
        for trait in QuizTrait.allCases {
            #expect(Orbit.all.filter { $0.trait == trait }.count == 1, "\(trait)")
        }
    }

    @Test func everyQuestionOffersEveryTraitOnce() {
        for question in Quiz.questions {
            #expect(question.options.count == QuizTrait.allCases.count)
            #expect(Set(question.options.map(\.trait)) == Set(QuizTrait.allCases), "\(question.prompt)")
        }
    }

    @Test func quizMatchesAnOrbit() throws {
        var fan = FanProgress()
        #expect(throws: PrelaunchError.quizIncomplete) { _ = try fan.completeQuiz([.sound]) }
        let orbit = try fan.completeQuiz([.sound, .story, .sound])
        #expect(orbit.id == "echo-frequency")
        #expect(Quiz.match([.build, .style, .lead]).id == "studio-os")   // all different: the first answer wins
        #expect(fan.points == 25)
    }

    /// All 216 ways to answer three questions, checked against a plain rule:
    /// the trait picked twice wins; when all three differ, the first answer wins.
    @Test func everyAnswerCombinationFollowsTheRule() {
        for a in QuizTrait.allCases {
            for b in QuizTrait.allCases {
                for c in QuizTrait.allCases {
                    let expected: QuizTrait = (a == b || a == c) ? a : (b == c ? b : a)
                    #expect(Quiz.match([a, b, c]).trait == expected, "answers \(a), \(b), \(c)")
                }
            }
        }
    }
}

// MARK: - Share captions

@Suite("Share captions") struct ShareTests {
    private let moments: [Date] = [
        Eotheverse.launch.addingTimeInterval(-108 * 86_400),   // prelaunch
        Eotheverse.launch.addingTimeInterval(-1),              // last second before launch
        Eotheverse.launch.addingTimeInterval(60),              // launch day
        Eotheverse.launch.addingTimeInterval(200_000),         // live
    ]

    @Test func captionsFitEveryPlatformInEveryPhase() {
        for moment in moments {
            let countdown = Countdown(now: moment)
            for platform in Platform.allCases {
                for orbit in [nil] + Orbit.all.map(Optional.some) {
                    let caption = ShareKit.caption(for: platform, orbit: orbit, countdown: countdown)
                    #expect(caption.count <= platform.captionLimit, "\(platform) \(orbit?.id ?? "no orbit")")
                    #expect(caption.contains(Eotheverse.hashtag), "\(platform) keeps the hashtag")
                }
            }
        }
    }

    @Test func captionsNameTheRightAccount() {
        let c = Countdown(now: moments[0])
        #expect(ShareKit.caption(for: .x, orbit: nil, countdown: c).contains("@Bassam_AnovA"))
        #expect(ShareKit.caption(for: .facebook, orbit: nil, countdown: c).contains("facebook.com/classybassy"))
        #expect(ShareKit.caption(for: .instagram, orbit: nil, countdown: c).contains("@bassamanova"))
    }

    @Test func captionsMentionTheChosenOrbit() throws {
        let c = Countdown(now: moments[0])
        let orbit = try #require(Orbit.named("novalatch"))
        #expect(ShareKit.caption(for: .instagram, orbit: orbit, countdown: c).contains("NovaLatch"))
        #expect(ShareKit.caption(for: .instagram, orbit: nil, countdown: c).contains("Pick your orbit."))
    }

    @Test func platformLimitsMatchTheNetworks() {
        #expect(Platform.x.captionLimit == 280)
        #expect(Platform.threads.captionLimit == 500)
        #expect(Platform.instagram.captionLimit == 2_200)
    }
}

// MARK: - Questions and links

@Suite("Answers and links") struct AnswersAndLinksTests {
    @Test func fanQuestionsAreAnsweredOnce() {
        #expect(FAQ.all.count == 10)
        #expect(Set(FAQ.all.map(\.question)).count == FAQ.all.count)
        #expect(FAQ.all.allSatisfy { !$0.answer.isEmpty })
    }

    @Test func warpAnswerUsesTheGamesRealPoints() throws {
        let answer = try #require(FAQ.all.first { $0.question == "What are warp points?" }).answer
        for action in PrelaunchAction.allCases {
            #expect(answer.contains("(\(action.points))") || answer.contains("(\(action.points),"))
        }
        #expect(WarpLevel.name(for: 50) == "Warp 1")              // "every 50 points is a warp level"
    }

    @Test func theEmailAnswerIsHonestAboutThePreview() throws {
        let answer = try #require(FAQ.all.first { $0.question == "What happens to my email?" }).answer
        #expect(answer.contains("stays on your device"))
        #expect(answer.contains("consent"))
    }

    @Test func voteClosesBeforeLaunch() throws {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "America/New_York")
        f.dateFormat = "MMMM d, yyyy"
        let closes = try #require(f.date(from: FAQ.voteCloses))
        #expect(closes < Eotheverse.launch)
    }

    @Test func everyAccountHasAPublicLink() {
        let urls = Eotheverse.handles.map(\.url.absoluteString)
        #expect(urls.contains("https://x.com/Bassam_AnovA"))
        #expect(urls.contains("https://www.facebook.com/classybassy"))
        #expect(urls.contains("https://www.linkedin.com/in/bassam-s-faraj-jr"))
        #expect(Set(urls).count == urls.count)
    }

    @Test func profileLinksUseSecureAddresses() {
        for handle in Eotheverse.handles {
            #expect(handle.url.scheme == "https", "\(handle.display)")
            #expect(handle.url.host?.contains(".") == true)
            #expect(handle.url.absoluteString.contains(handle.name))
        }
    }

    /// The app's follow links and branding/links.json must list the same accounts.
    /// The file only exists in a full checkout, so the test skips itself elsewhere.
    @Test(.enabled(if: FileManager.default.fileExists(atPath: "branding/links.json")))
    func appLinksMatchTheLinksFile() throws {
        struct LinksFile: Decodable { struct Link: Decodable { let url: String }; let links: [Link] }
        let data = try Data(contentsOf: URL(fileURLWithPath: "branding/links.json"))
        let file = try JSONDecoder().decode(LinksFile.self, from: data)
        #expect(Set(file.links.map(\.url)) == Set(Eotheverse.handles.map(\.url.absoluteString)))
    }
}
