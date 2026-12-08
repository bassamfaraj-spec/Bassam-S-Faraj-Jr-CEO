//
//  AccessibilityTests.swift
//  The Network Beyond: Apple's accessibility audit on every screen.
//
//  performAccessibilityAudit() checks what VoiceOver, Voice Control, Dynamic Type and
//  Switch Control need: labels, tap-target sizes, clipped text, contrast and more.
//
//  The "Lab" plan runs this class twice, once at the default text size and once at
//  the largest accessibility size (TNB_TEXT_SIZE), which is where layouts break.
//
//  Contrast is reported but doesn't fail the run: the app draws text over a gradient,
//  and the owner decides what to change. Everything else must pass.
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import XCTest

final class AccessibilityTests: TNBUITestCase {
    /// Every audit except contrast.
    private var mustPass: XCUIAccessibilityAuditType {
        var types = XCUIAccessibilityAuditType.all
        types.remove(.contrast)
        return types
    }

    @MainActor
    func testEveryScreenPassesTheAudit() throws {
        launchApp()
        for tab in Self.tabs {
            openTab(tab.name)
            try XCTContext.runActivity(named: "Audit: \(tab.name)") { _ in
                try app.performAccessibilityAudit(for: mustPass)
            }
        }
    }

    @MainActor
    func testContrastIsReportedForEveryScreen() throws {
        launchApp()
        for tab in Self.tabs {
            openTab(tab.name)
            XCTContext.runActivity(named: "Contrast: \(tab.name)") { activity in
                do {
                    try app.performAccessibilityAudit(for: .contrast) { issue in
                        let note = XCTAttachment(string: "\(issue.compactDescription): \(issue.detailedDescription)")
                        note.lifetime = .keepAlways
                        activity.add(note)
                        return true                           // recorded, not failed
                    }
                } catch {
                    XCTFail("The contrast audit itself failed to run: \(error)")
                }
            }
        }
    }

    @MainActor
    func testEveryButtonHasAName() {
        launchApp()
        for tab in Self.tabs {
            openTab(tab.name)
            for index in 0..<min(app.buttons.count, 40) {
                let element = app.buttons.element(boundBy: index)
                guard element.exists, element.isHittable else { continue }
                XCTAssertFalse(element.label.isEmpty, "A button on \(tab.name) has no name for VoiceOver (index \(index))")
            }
        }
    }

    @MainActor
    func testTheCountdownIsOneSentenceForVoiceOver() {
        launchApp()
        let spoken = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'to go'")).firstMatch
        // After launch day the card has no digits, so only check while the countdown is running.
        if app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'days to launch'")).firstMatch.exists {
            XCTAssertTrue(spoken.waitForExistence(timeout: 5), "The digits should read as one sentence")
        }
    }
}
