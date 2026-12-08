//
//  ScreenshotTests.swift
//  The Network Beyond: App Store and TestFlight screenshots, taken by the app itself.
//
//  Run the "Screenshots" plan on the devices App Store Connect asks for (see
//  TestFlight/RELEASE-CHECKLIST.md). Each picture is attached to the test report with a
//  numbered name, so Xcode and Xcode Cloud keep them. Export them from the report.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import XCTest

final class ScreenshotTests: TNBUITestCase {
    @MainActor
    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testStoreScreenshots() {
        launchApp()
        XCTAssertTrue(app.staticTexts["The Network Beyond"].waitForExistence(timeout: 10))
        snap("01-launch-countdown")

        app.buttons["Daily check-in"].tap()
        XCTAssertTrue(app.staticTexts["5 pts"].waitForExistence(timeout: 5))
        snap("02-warp-level")

        openTab("Orbits")
        let echo = button(containing: "Echo Frequency")
        XCTAssertTrue(echo.waitForExistence(timeout: 5))
        echo.tap()
        snap("03-orbits-vote")

        openTab("Quiz")
        for answer in ["In the studio on a hook", "Perfect pitch", "New music first"] {
            let option = button(containing: answer)
            scrollTo(option)
            option.tap()
        }
        snap("04-quiz")

        openTab("Share")
        XCTAssertTrue(app.navigationBars["Share the countdown"].waitForExistence(timeout: 5))
        snap("05-share")
    }
}
