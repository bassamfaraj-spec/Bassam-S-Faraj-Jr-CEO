//
//  FlowTests.swift
//  The Network Beyond: smoke and flow tests, one screen at a time.
//
//  These tap through what a fan does. They were written without Xcode in reach, so the first
//  run on a Mac may need a selector adjusted. See TheNetworkBeyond-Xcode/LAB.md.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import XCTest

final class SmokeTests: TNBUITestCase {
    @MainActor
    func testLaunchShowsTheTitleAndTheCountdown() {
        launchApp()
        XCTAssertTrue(app.staticTexts["The Network Beyond"].waitForExistence(timeout: 10))
        // Before launch it reads "N days to launch"; the later phases have their own wording.
        let headline = app.staticTexts.matching(NSPredicate(
            format: "label MATCHES %@", ".*(days to launch|Launch day is here|is live)")).firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Daily check-in"].exists)
    }

    @MainActor
    func testEveryTabOpensItsScreen() {
        launchApp()
        for tab in Self.tabs {
            openTab(tab.name)
            if let title = tab.title {
                XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "\(tab.name) should show “\(title)”")
            } else {
                XCTAssertTrue(app.buttons["Daily check-in"].waitForExistence(timeout: 5))
            }
        }
    }

    @MainActor
    func testAllSixOrbitsAreListed() {
        launchApp()
        openTab("Orbits")
        for name in ["Going Beyond", "Echo Frequency", "Metasphere", "NovaLatch", "BSFJ Studio OS", "ClassyBassy"] {
            let row = button(containing: name)
            if !row.exists { app.swipeUp() }
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(name) should be listed")
        }
    }

    @MainActor
    func testOhioIsNotShownToFans() {
        launchApp()
        for tab in Self.tabs {
            openTab(tab.name)
            XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'OH-01'")).firstMatch.exists)
        }
    }
}

final class FlowTests: TNBUITestCase {
    @MainActor
    func testDailyCheckInScoresOncePerDay() {
        launchApp()
        let checkIn = app.buttons["Daily check-in"]
        XCTAssertTrue(checkIn.waitForExistence(timeout: 10))
        checkIn.tap()
        XCTAssertTrue(app.staticTexts["+5 · Checked in for today"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["5 pts"].exists)

        checkIn.tap()
        XCTAssertTrue(label(startingWith: "Already done: checked in").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["5 pts"].exists, "A second check-in must not score")
    }

    @MainActor
    func testWaitlistAsksForConsentThenAValidEmail() {
        launchApp()
        let email = app.textFields["Email"]
        scrollTo(email)
        email.tap()
        email.typeText("fan@example.com")

        let join = app.buttons["Join the waitlist (+50)"]
        scrollTo(join)
        join.tap()
        XCTAssertTrue(app.staticTexts["Tick the box to agree to launch emails first."].waitForExistence(timeout: 5),
                      "Joining without consent must be refused")

        let consent = app.switches.firstMatch
        scrollTo(consent)
        consent.tap()
        email.tap()
        email.clearAndType("not-an-email")
        scrollTo(join)
        join.tap()
        XCTAssertTrue(app.staticTexts["That email address doesn't look right."].waitForExistence(timeout: 5))

        email.tap()
        email.clearAndType("fan@example.com")
        scrollTo(join)
        join.tap()
        XCTAssertTrue(app.staticTexts["+50 · You're on the waitlist"].waitForExistence(timeout: 5))
        XCTAssertTrue(label(startingWith: "You're on the list as fan@example.com").waitForExistence(timeout: 5))
    }

    @MainActor
    func testVotingMarksTheChosenOrbit() {
        launchApp()
        openTab("Orbits")
        let echo = button(containing: "Echo Frequency")
        XCTAssertTrue(echo.waitForExistence(timeout: 5))
        XCTAssertFalse(echo.isSelected)
        echo.tap()
        XCTAssertTrue(echo.isSelected, "The voted orbit should read as selected (VoiceOver says “selected”)")
    }

    @MainActor
    func testQuizFindsAnOrbit() {
        launchApp()
        openTab("Quiz")
        for answer in ["In the studio on a hook", "Perfect pitch", "New music first"] {
            let option = button(containing: answer)
            scrollTo(option)
            option.tap()
        }
        let find = app.buttons["Find my orbit"]
        scrollTo(find)
        XCTAssertTrue(find.isEnabled, "Three answers should unlock the button")
        find.tap()
        XCTAssertTrue(label(startingWith: "You're in Echo Frequency").waitForExistence(timeout: 5))
    }

    @MainActor
    func testQuizButtonStaysOffUntilEveryQuestionIsAnswered() {
        launchApp()
        openTab("Quiz")
        let find = app.buttons["Find my orbit"]
        scrollTo(find)
        XCTAssertFalse(find.isEnabled)
    }

    @MainActor
    func testShareScreenShowsACaptionThatFitsItsLimit() {
        launchApp()
        openTab("Share")
        let header = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'your caption'")).firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 5))
        // The header reads "Your caption · 187/2200".
        let counts = header.label.components(separatedBy: CharacterSet(charactersIn: "· ")).last ?? ""
        let parts = counts.split(separator: "/").compactMap { Int($0) }
        XCTAssertEqual(parts.count, 2, "Expected “used/limit” in “\(header.label)”")
        if parts.count == 2 { XCTAssertLessThanOrEqual(parts[0], parts[1]) }
    }

    @MainActor
    func testProgressIsKeptAcrossARelaunch() {
        launchApp()
        app.buttons["Daily check-in"].tap()
        XCTAssertTrue(app.staticTexts["5 pts"].waitForExistence(timeout: 5))
        app.terminate()

        // No -reset-progress this time: the app should remember the check-in.
        let again = XCUIApplication()
        again.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        again.launch()
        XCTAssertTrue(again.staticTexts["5 pts"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testRotatingKeepsTheScreenAndTheScore() {
        launchApp()
        app.buttons["Daily check-in"].tap()
        XCTAssertTrue(app.staticTexts["5 pts"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.staticTexts["5 pts"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.staticTexts["5 pts"].waitForExistence(timeout: 5))
    }
}

private extension XCUIElement {
    /// Replaces whatever is in a text field.
    @MainActor
    func clearAndType(_ text: String) {
        guard let current = value as? String, !current.isEmpty, current != "Email" else {
            typeText(text)
            return
        }
        typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        typeText(text)
    }
}
