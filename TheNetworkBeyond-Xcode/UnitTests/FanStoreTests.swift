//
//  FanStoreTests.swift
//  The Network Beyond: tests for the on-device store behind the screens.
//
//  FanStore lives in the app, so these tests only build where SwiftUI exists
//  (Xcode, Xcode Cloud). The Linux checks skip this file.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

#if canImport(SwiftUI)
import Foundation
import Testing
@testable import TheNetworkBeyond

/// These share one saved copy of the progress (UserDefaults), so they run one after another.
@MainActor
@Suite("Fan store", .serialized) struct FanStoreTests {
    /// The key the app saves under. If it changes, fans lose their progress, so the test pins it.
    static let key = "network-beyond.progress"

    init() { UserDefaults.standard.removeObject(forKey: Self.key) }

    @Test func startsAsANewFan() {
        let store = FanStore()
        #expect(store.progress.points == 0)
        #expect(store.progress.waitlistEmail == nil)
        #expect(store.message == nil)
    }

    @Test func aSuccessfulActionScoresAndSaysSo() {
        let store = FanStore()
        store.run({ try $0.checkIn(on: .now) }, success: "+5 · Checked in for today")
        #expect(store.progress.points == 5)
        #expect(store.message == "+5 · Checked in for today")
    }

    @Test func progressIsSavedAndLoadedByTheNextLaunch() {
        let first = FanStore()
        first.run({ try $0.vote(for: "echo-frequency") }, success: "voted")
        let second = FanStore()                                    // a new launch reads what was saved
        #expect(second.progress.votedOrbit == "echo-frequency")
        #expect(second.progress.points == 10)
    }

    @Test func savedDataIsStoredUnderTheExpectedKey() {
        let store = FanStore()
        store.run({ try $0.checkIn(on: .now) }, success: "ok")
        #expect(UserDefaults.standard.data(forKey: Self.key) != nil)
    }

    @Test func unreadableSavedDataStartsFresh() {
        UserDefaults.standard.set(Data("not json".utf8), forKey: Self.key)
        let store = FanStore()
        #expect(store.progress.points == 0)
    }

    @Test func eachMistakeGetsItsOwnPlainMessage() {
        let store = FanStore()

        store.run({ try $0.joinWaitlist(email: "fan@example.com", consent: false) }, success: "x")
        #expect(store.message == "Tick the box to agree to launch emails first.")

        store.run({ try $0.joinWaitlist(email: "not an email", consent: true) }, success: "x")
        #expect(store.message == "That email address doesn't look right.")

        store.run({ try $0.vote(for: "nowhere") }, success: "x")
        #expect(store.message == "That orbit isn't open yet.")

        store.run({ _ = try $0.completeQuiz([]) }, success: "x")
        #expect(store.message == "Answer every question first.")

        store.run({ try $0.checkIn(on: .now) }, success: "first")
        store.run({ try $0.checkIn(on: .now) }, success: "second")
        #expect(store.message?.hasPrefix("Already done: checked in") == true)
    }

    @Test func aFailedActionLeavesProgressUntouched() {
        let store = FanStore()
        store.run({ try $0.vote(for: "novalatch") }, success: "voted")
        let before = store.progress
        store.run({ try $0.joinWaitlist(email: "bad", consent: true) }, success: "x")
        #expect(store.progress == before)
    }

    @Test func resetStartsOver() {
        let store = FanStore()
        store.run({ try $0.vote(for: "novalatch") }, success: "voted")
        store.reset()
        #expect(store.progress.points == 0)
        #expect(store.message == "Progress reset.")
        #expect(FanStore().progress.points == 0)                  // and the reset is saved
    }
}
#endif
