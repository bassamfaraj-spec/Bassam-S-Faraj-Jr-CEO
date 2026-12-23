//
//  NetworkBeyondTests.swift
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation
import Testing
@testable import NetworkBeyondKit

@Suite struct NetworkBeyondTests {
    let iso = ISO8601DateFormatter()

    @Test func launchIsMidnightEasternMarch26() {
        #expect(iso.string(from: Eotheverse.launch) == "2027-03-26T04:00:00Z")
        #expect(Eotheverse.credit == "The Eotheverse presents The Network Beyond, from The Brand of Bassam")
    }

    @Test func countdownPhases() {
        let now = iso.date(from: "2026-12-07T06:30:00Z")!
        let c = Countdown(now: now)
        #expect(c.phase == .prelaunch)
        #expect(c.days == 108)
        #expect(Countdown(now: Eotheverse.launch.addingTimeInterval(3600)).phase == .launchDay)
        #expect(Countdown(now: Eotheverse.launch.addingTimeInterval(200_000)).phase == .live)
    }

    @Test func warpLevels() {
        #expect(WarpLevel.name(for: 0) == "Impulse")
        #expect(WarpLevel.name(for: 50) == "Warp 1")
        #expect(WarpLevel.name(for: 10_000) == "Warp 9")
        #expect(WarpLevel.toNext(30) == 20)
        #expect(WarpLevel.toNext(450) == nil)
    }

    @Test func fanEarnsPointsOncePerAction() throws {
        var fan = FanProgress()
        let day = iso.date(from: "2026-12-07T15:00:00Z")!
        var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
        try fan.checkIn(on: day, calendar: utc)
        #expect(throws: PrelaunchError.self) { try fan.checkIn(on: day, calendar: utc) }
        try fan.vote(for: "echo-frequency")
        try fan.vote(for: "metasphere")              // change is free
        #expect(fan.votedOrbit == "metasphere")
        #expect(throws: PrelaunchError.unknownOrbit("ohio")) { try fan.vote(for: "ohio") }
        for _ in 0..<5 { fan.recordShare() }        // only 3 score
        #expect(fan.points == 5 + 10 + 45)
    }

    @Test func waitlistNeedsConsentAndAValidEmail() throws {
        var fan = FanProgress()
        #expect(throws: PrelaunchError.consentRequired) { try fan.joinWaitlist(email: "a@example.com", consent: false) }
        #expect(throws: PrelaunchError.invalidEmail) { try fan.joinWaitlist(email: "not-an-email", consent: true) }
        try fan.joinWaitlist(email: " Fan@Example.com ", consent: true)
        #expect(fan.waitlistEmail == "fan@example.com")
        #expect(fan.points == 50)
    }

    @Test func quizMatchesAnOrbit() throws {
        var fan = FanProgress()
        #expect(throws: PrelaunchError.quizIncomplete) { _ = try fan.completeQuiz([.sound]) }
        let orbit = try fan.completeQuiz([.sound, .story, .sound])
        #expect(orbit.id == "echo-frequency")
        #expect(Quiz.match([.build, .style, .lead]).id == "studio-os")   // tie → first answer
        #expect(fan.points == 25)
    }

    @Test func orbitsAreRealProjectsAndOhioIsNotListed() {
        #expect(Set(Orbit.all.map(\.projectCode)) == ["BRAND-01", "MUS-01", "TV-01", "INV-01", "APP-01"])
        #expect(Set(Orbit.all.map(\.id)).count == Orbit.all.count)
    }

    @Test func captionsFitEveryPlatform() {
        let c = Countdown(now: iso.date(from: "2026-12-07T06:30:00Z")!)
        for p in Platform.allCases {
            for o in [nil] + Orbit.all.map(Optional.some) {
                #expect(ShareKit.caption(for: p, orbit: o, countdown: c).count <= p.captionLimit)
            }
        }
        #expect(ShareKit.caption(for: .x, orbit: nil, countdown: c).contains("@Bassam_AnovA"))
        #expect(ShareKit.caption(for: .facebook, orbit: nil, countdown: c).contains("facebook.com/classybassy"))
    }

    @Test func progressSurvivesSaving() throws {
        var fan = FanProgress()
        try fan.vote(for: "novalatch")
        let back = try JSONDecoder().decode(FanProgress.self, from: JSONEncoder().encode(fan))
        #expect(back == fan)
    }
}

@Suite struct AnswersAndLinksTests {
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
        #expect(WarpLevel.name(for: 50) == "Warp 1")   // "every 50 points is a warp level"
    }

    @Test func voteClosesBeforeLaunch() throws {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "America/New_York")
        f.dateFormat = "MMMM d, yyyy"
        let closes = try #require(f.date(from: FAQ.voteCloses))
        #expect(closes < Eotheverse.launch)
    }

    @Test func voteCounterOpensEachOrbitAndClosesAt9AMOnMarch19() throws {
        for orbit in Orbit.all {
            #expect(VoteCounter.link(for: orbit.id)?.absoluteString == "https://vote.phoenixhovan.com/vote?orbit=\(orbit.id)")
        }
        #expect(VoteCounter.link(for: "ohio") == nil)
        var ny = Calendar(identifier: .gregorian)
        ny.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let c = ny.dateComponents([.year, .month, .day, .hour, .minute], from: VoteCounter.closes)
        #expect([c.year, c.month, c.day, c.hour, c.minute] == [2027, 3, 19, 9, 0])
        #expect(VoteCounter.closes < Eotheverse.launch)
    }

    @Test func everyAccountHasAPublicLink() {
        let urls = Eotheverse.handles.map(\.url.absoluteString)
        #expect(urls.contains("https://x.com/Bassam_AnovA"))
        #expect(urls.contains("https://www.facebook.com/classybassy"))
        #expect(urls.contains("https://www.linkedin.com/in/bassam-s-faraj-jr"))
        #expect(Set(urls).count == urls.count)
    }

    /// The app's follow links and branding/links.json must list the same accounts.
    @Test(.enabled(if: FileManager.default.fileExists(atPath: "branding/links.json")))
    func appLinksMatchTheLinksFile() throws {
        struct LinksFile: Decodable { struct Link: Decodable { let url: String }; let links: [Link] }
        let data = try Data(contentsOf: URL(fileURLWithPath: "branding/links.json"))
        let file = try JSONDecoder().decode(LinksFile.self, from: data)
        #expect(Set(file.links.map(\.url)) == Set(Eotheverse.handles.map(\.url.absoluteString)))
    }
}
