//
//  NetworkBeyond.swift
//  The Network Beyond — shared model
//
//  The Eotheverse presents The Network Beyond, from The Brand of Bassam.
//  This file has no UI and no Apple-only imports, so the same code runs in
//  the iOS/macOS app (Xcode, Swift Playgrounds) and in the Linux test suite.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import Foundation

// MARK: - Identity

public enum Eotheverse {
    public static let universe = "The Eotheverse"
    public static let network = "The Network Beyond"
    public static let presenter = "The Brand of Bassam"
    public static let owner = "Bassam S Faraj Jr"
    public static let credit = "\(universe) presents \(network), from \(presenter)"
    public static let hashtag = "#TheNetworkBeyond"

    /// Launch: Friday, March 26, 2027, 12:00 AM Eastern (EDT, UTC−4).
    public static let launch: Date = {
        var c = DateComponents()
        c.year = 2027; c.month = 3; c.day = 26; c.hour = 4 // 04:00 UTC = 00:00 EDT
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.date(from: c)!
    }()

    public static let handles: [Handle] = [
        Handle(platform: .instagram, name: "bassamanova"),
        Handle(platform: .x, name: "Bassam_AnovA"),
        Handle(platform: .threads, name: "bassamanova"),
        Handle(platform: .instagram, name: "classybassy"),
        Handle(platform: .facebook, name: "classybassy", title: "classybassy"),
        Handle(platform: .x, name: "classybassy"),
        Handle(platform: .threads, name: "classybassy"),
        Handle(platform: .linkedin, name: "bassam-s-faraj-jr", title: "Bassam S Faraj Jr"),
    ]
    public static let businessEmail = "business@phoenixhovan.com"
}

public enum Platform: String, Codable, CaseIterable, Sendable {
    case instagram = "Instagram", x = "X", threads = "Threads", facebook = "Facebook", linkedin = "LinkedIn"

    /// Longest caption each platform accepts.
    public var captionLimit: Int {
        switch self {
        case .x: 280
        case .threads: 500
        case .instagram: 2200
        case .facebook: 63_206
        case .linkedin: 3000
        }
    }
}

public struct Handle: Codable, Hashable, Sendable {
    public let platform: Platform
    public let name: String
    /// Shown in place of "@name", e.g. a LinkedIn profile's full name.
    public var title: String? = nil

    public var display: String { title ?? "@\(name)" }

    /// The public profile address (the same list as branding/links.json).
    public var url: URL {
        let address = switch platform {
        case .instagram: "https://www.instagram.com/\(name)"
        case .x: "https://x.com/\(name)"
        case .threads: "https://www.threads.net/@\(name)"
        case .facebook: "https://www.facebook.com/\(name)"
        case .linkedin: "https://www.linkedin.com/in/\(name)"
        }
        return URL(string: address)!
    }
}

// MARK: - Orbits

/// A channel of The Network Beyond. Each orbit is one of Bassam's real
/// projects; its status says honestly how far along it is.
public struct Orbit: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let tagline: String
    public let projectCode: String
    public let colorHex: String
    public let symbol: String          // SF Symbol name used by the app
    public let status: String
    /// Quiz trait each orbit scores on.
    public let trait: Trait
}

public enum Trait: String, Codable, CaseIterable, Sendable {
    case sound, story, invent, build, lead, style
}

public extension Orbit {
    static let all: [Orbit] = [
        Orbit(id: "going-beyond", name: "Going Beyond", tagline: "The founder's channel: the work, in the open",
              projectCode: "BRAND-01", colorHex: "#D2461F", symbol: "flame.fill", status: "Prelaunch", trait: .lead),
        Orbit(id: "echo-frequency", name: "Echo Frequency", tagline: "Music from the first verse to the master",
              projectCode: "MUS-01", colorHex: "#7A5CFF", symbol: "waveform", status: "Writing", trait: .sound),
        Orbit(id: "metasphere", name: "Metasphere", tagline: "Series and stories in development",
              projectCode: "TV-01", colorHex: "#1E9BD7", symbol: "sparkles.tv", status: "Development", trait: .story),
        Orbit(id: "novalatch", name: "NovaLatch", tagline: "An invention, from sketch to prototype",
              projectCode: "INV-01", colorHex: "#E8B21E", symbol: "lightbulb.max.fill", status: "Concept", trait: .invent),
        Orbit(id: "studio-os", name: "BSFJ Studio OS", tagline: "The software running the studio",
              projectCode: "APP-01", colorHex: "#18A889", symbol: "cpu", status: "Prototype", trait: .build),
        Orbit(id: "classy-bassy", name: "ClassyBassy", tagline: "Style, tech and leisure picks",
              projectCode: "BRAND-01", colorHex: "#E2577E", symbol: "eyeglasses", status: "Prelaunch", trait: .style),
    ]

    static func named(_ id: String) -> Orbit? { all.first { $0.id == id } }
}

// MARK: - Countdown

public struct Countdown: Equatable, Sendable {
    public enum Phase: String, Sendable { case prelaunch, launchDay, live }

    public let days: Int, hours: Int, minutes: Int, seconds: Int
    public let phase: Phase

    public init(now: Date, launch: Date = Eotheverse.launch) {
        let remaining = Int(launch.timeIntervalSince(now).rounded(.down))
        if remaining > 0 {
            days = remaining / 86_400
            hours = remaining % 86_400 / 3600
            minutes = remaining % 3600 / 60
            seconds = remaining % 60
            phase = .prelaunch
        } else {
            days = 0; hours = 0; minutes = 0; seconds = 0
            phase = remaining > -86_400 ? .launchDay : .live
        }
    }

    public var headline: String {
        switch phase {
        case .prelaunch: "\(days) days to launch"
        case .launchDay: "Launch day is here"
        case .live: "The Network Beyond is live"
        }
    }
}

// MARK: - Warp points (prelaunch game)

public enum PrelaunchAction: String, Codable, CaseIterable, Sendable {
    case dailyCheckIn, vote, quiz, share, invite, joinWaitlist

    public var points: Int {
        switch self {
        case .dailyCheckIn: 5
        case .vote: 10
        case .share: 15
        case .invite: 20
        case .quiz: 25
        case .joinWaitlist: 50
        }
    }
}

public enum WarpLevel {
    /// Impulse, then Warp 1 every 50 points up to Warp 9.
    public static func level(for points: Int) -> Int { min(9, max(0, points) / 50) }
    public static func name(for points: Int) -> String {
        let l = level(for: points)
        return l == 0 ? "Impulse" : "Warp \(l)"
    }
    /// Points still needed for the next level, or nil at Warp 9.
    public static func toNext(_ points: Int) -> Int? {
        let l = level(for: points)
        return l >= 9 ? nil : (l + 1) * 50 - max(0, points)
    }
}

// MARK: - Fan state

public enum PrelaunchError: Error, Equatable {
    case alreadyDone(String)
    case unknownOrbit(String)
    case consentRequired
    case invalidEmail
    case quizIncomplete
}

/// One fan's prelaunch progress. Codable so the app can keep it on device.
public struct FanProgress: Codable, Equatable, Sendable {
    public private(set) var points = 0
    public private(set) var votedOrbit: String?
    public private(set) var quizOrbit: String?
    public private(set) var checkIns: Set<String> = []     // yyyy-MM-dd
    public private(set) var shares = 0
    public private(set) var waitlistEmail: String?
    public private(set) var history: [String] = []

    public init() {}

    public var levelName: String { WarpLevel.name(for: points) }

    private mutating func award(_ action: PrelaunchAction, _ note: String) {
        points += action.points
        history.append("+\(action.points) \(note)")
    }

    public mutating func checkIn(on date: Date, calendar: Calendar = .current) throws {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let key = String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
        guard !checkIns.contains(key) else { throw PrelaunchError.alreadyDone("checked in \(key)") }
        checkIns.insert(key)
        award(.dailyCheckIn, "daily check-in")
    }

    /// Vote for the orbit that should open first. One vote; changing it is free.
    public mutating func vote(for orbitID: String) throws {
        guard Orbit.named(orbitID) != nil else { throw PrelaunchError.unknownOrbit(orbitID) }
        if votedOrbit == nil { award(.vote, "voted") }
        votedOrbit = orbitID
    }

    public mutating func completeQuiz(_ answers: [Trait]) throws -> Orbit {
        guard answers.count == Quiz.questions.count else { throw PrelaunchError.quizIncomplete }
        let orbit = Quiz.match(answers)
        if quizOrbit == nil { award(.quiz, "found your orbit") }
        quizOrbit = orbit.id
        return orbit
    }

    /// Up to three shares a day earn points; more are allowed but score nothing.
    public mutating func recordShare() {
        shares += 1
        if shares <= 3 { award(.share, "shared") }
    }

    public mutating func joinWaitlist(email: String, consent: Bool) throws {
        guard consent else { throw PrelaunchError.consentRequired }
        let e = email.trimmingCharacters(in: .whitespaces)
        let parts = e.split(separator: "@")
        guard parts.count == 2, parts[1].contains("."), !parts[0].isEmpty, !e.contains(" ") else {
            throw PrelaunchError.invalidEmail
        }
        guard waitlistEmail == nil else { throw PrelaunchError.alreadyDone("on the waitlist") }
        waitlistEmail = e.lowercased()
        award(.joinWaitlist, "joined the waitlist")
    }
}

// MARK: - Orbit quiz

public struct QuizQuestion: Sendable {
    public let prompt: String
    public let options: [(text: String, trait: Trait)]
}

public enum Quiz {
    public static let questions: [QuizQuestion] = [
        QuizQuestion(prompt: "Friday night, you're…", options: [
            ("In the studio on a hook", .sound), ("Binge-watching a new series", .story),
            ("Sketching something that doesn't exist yet", .invent), ("Shipping code", .build),
            ("Planning the next big move", .lead), ("Dressed for somewhere good", .style)]),
        QuizQuestion(prompt: "Pick a superpower", options: [
            ("Perfect pitch", .sound), ("Living inside any story", .story), ("Seeing how anything works", .invent),
            ("Building apps by thinking", .build), ("Getting the room to move", .lead), ("Always knowing what's next", .style)]),
        QuizQuestion(prompt: "What do you want from The Network Beyond?", options: [
            ("New music first", .sound), ("Shows and behind-the-scenes", .story), ("Inventions and demos", .invent),
            ("Tools I can use", .build), ("How the founder works", .lead), ("Picks and drops", .style)]),
    ]

    /// Most-picked trait wins; ties go to the earliest answer.
    public static func match(_ answers: [Trait]) -> Orbit {
        var counts: [Trait: Int] = [:]
        for a in answers { counts[a, default: 0] += 1 }
        let best = answers.max { counts[$0]! < counts[$1]! || (counts[$0]! == counts[$1]! && answers.firstIndex(of: $0)! > answers.firstIndex(of: $1)!) }
        let trait = best ?? .lead
        return Orbit.all.first { $0.trait == trait } ?? Orbit.all[0]
    }
}

// MARK: - Counting the vote (services/orbit-vote, branding/ORBIT-VOTE.md)

/// The app and the prelaunch page keep a fan's pick on their device. The
/// counter at vote.phoenixhovan.com keeps one vote per browser, and the totals.
public enum VoteCounter {
    /// Voting closes at 9 AM Eastern (EDT) on Friday, March 19, 2027,
    /// three hours before the noon post that names the first orbit.
    public static let closes = Date(timeIntervalSince1970: 1_805_461_200)
    public static let closesText = "9 AM Eastern on March 19, 2027"

    /// Opens the counter with this orbit ready to count.
    public static func link(for orbitID: String) -> URL? {
        guard Orbit.named(orbitID) != nil else { return nil }
        return URL(string: "https://vote.phoenixhovan.com/vote?orbit=\(orbitID)")
    }
}

// MARK: - Questions fans ask (same answers as branding/EOTHEVERSE-ANSWERS.md)

public struct FAQItem: Codable, Hashable, Identifiable, Sendable {
    public let question: String
    public let answer: String
    public var id: String { question }
}

public enum FAQ {
    /// The day the orbit vote closes; the winner opens first on launch day.
    public static let voteCloses = "March 19, 2027"

    public static let all: [FAQItem] = {
        let p = { (a: PrelaunchAction) in a.points }
        return [
            FAQItem(question: "What is The Network Beyond?",
                    answer: "The fan network of \(Eotheverse.universe), from \(Eotheverse.presenter): six orbits in one place — music, series, inventions, software, style and the founder's channel."),
            FAQItem(question: "When does it launch?", answer: "Friday, March 26, 2027."),
            FAQItem(question: "How do I get in early?",
                    answer: "Join the waitlist, then check in, vote and share to earn warp points before launch."),
            FAQItem(question: "What are warp points?",
                    answer: "Points for checking in (\(p(.dailyCheckIn))), voting (\(p(.vote))), sharing (\(p(.share)), up to three shares), inviting (\(p(.invite))), the quiz (\(p(.quiz))) and joining the waitlist (\(p(.joinWaitlist))). Every 50 points is a warp level, from Impulse to Warp 9."),
            FAQItem(question: "Which orbit is mine?", answer: "Take the three-question quiz."),
            FAQItem(question: "Which orbit opens first?",
                    answer: "You decide. The orbit with the most votes by \(voteCloses) opens first on launch day."),
            FAQItem(question: "Does it cost anything?",
                    answer: "The waitlist and the prelaunch app are free. Membership details come before launch, and nothing is charged before then."),
            FAQItem(question: "What happens to my email?",
                    answer: "In this preview it stays on your device. Nothing is sent until the waitlist service and its privacy notice are live, and it is used only for launch news, with your consent."),
            FAQItem(question: "Where do I follow?",
                    answer: "Instagram and Threads @bassamanova and @classybassy, X @Bassam_AnovA and @classybassy, Facebook classybassy, LinkedIn Bassam S Faraj Jr."),
            FAQItem(question: "Business inquiries?", answer: Eotheverse.businessEmail),
        ]
    }()
}

// MARK: - Share captions

public enum ShareKit {
    public static func caption(for platform: Platform, orbit: Orbit?, countdown: Countdown) -> String {
        let orbitLine = orbit.map { "My orbit: \($0.name) — \($0.tagline)." } ?? "Pick your orbit."
        let when = countdown.phase == .prelaunch ? "\(countdown.days) days to go." : countdown.headline + "."
        let handle = switch platform {
        case .x: "@Bassam_AnovA"
        case .facebook: "facebook.com/classybassy"
        default: "@bassamanova"
        }
        var text = "\(Eotheverse.credit). \(orbitLine) \(when) Launching 3.26.27 — follow \(handle). \(Eotheverse.hashtag)"
        if text.count > platform.captionLimit {
            text = "\(Eotheverse.network) — 3.26.27. \(orbitLine) \(handle) \(Eotheverse.hashtag)"
        }
        if text.count > platform.captionLimit { text = String(text.prefix(platform.captionLimit)) }
        return text
    }
}
