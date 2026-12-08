//
//  TNBUITestCase.swift
//  The Network Beyond: shared helpers for the UI tests.
//
//  Every test starts as a new fan (-reset-progress) with English and US formats,
//  so results don't depend on what an earlier run saved or on the simulator's language.
//
//  The "Lab" test plan runs these tests twice. The second run sets TNB_TEXT_SIZE to the
//  largest accessibility text size, which this class passes to the app.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import XCTest

class TNBUITestCase: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Launches the app as a new fan. Pass `textSize` (for example
    /// "UICTContentSizeCategoryAccessibilityXXXL") to force a text size.
    @MainActor
    @discardableResult
    func launchApp(textSize: String? = nil, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = ["-reset-progress", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        let size = textSize ?? ProcessInfo.processInfo.environment["TNB_TEXT_SIZE"]
        if let size, !size.isEmpty {
            arguments += ["-UIPreferredContentSizeCategoryName", size]
        }
        app.launchArguments = arguments + extraArguments
        app.launch()
        self.app = app
        return app
    }

    /// The four tabs, in order, with the title each screen shows (the first has no title).
    static let tabs: [(name: String, title: String?)] = [
        ("Launch", nil),
        ("Orbits", "Which orbit opens first?"),
        ("Quiz", "Find your orbit"),
        ("Share", "Share the countdown"),
    ]

    @MainActor
    func openTab(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let inBar = app.tabBars.buttons[name]
        let tab = inBar.exists ? inBar : app.buttons[name]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "The \(name) tab should be on screen", file: file, line: line)
        tab.tap()
    }

    /// The first button whose name contains `text`.
    @MainActor
    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// The first element of any kind (text, label, group) whose name starts with `text`.
    @MainActor
    func label(startingWith text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    /// Scrolls until `element` can be tapped: first up the page, then back down if it sits above the screen.
    @MainActor
    func scrollTo(_ element: XCUIElement, maxSwipes: Int = 8, file: StaticString = #filePath, line: UInt = #line) {
        _ = element.waitForExistence(timeout: 5)
        var swipes = 0
        while !element.isHittable && swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        swipes = 0
        while !element.isHittable && swipes < maxSwipes * 2 {
            app.swipeDown()
            swipes += 1
        }
        XCTAssertTrue(element.isHittable, "\(element) should be reachable by scrolling", file: file, line: line)
    }
}
