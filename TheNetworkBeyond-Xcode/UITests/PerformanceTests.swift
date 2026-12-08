//
//  PerformanceTests.swift
//  The Network Beyond: launch, memory, CPU and scrolling measurements.
//
//  Run these through the TheNetworkBeyond-Performance scheme, which builds in Release,
//  the way the App Store build is made. A Debug build is far slower and measures nothing useful.
//
//  The numbers come from whatever device or simulator runs them, so they only compare with
//  earlier runs on the same one. In Xcode, open the test report and choose Set Baseline, and later
//  runs flag a regression. Phones in Xcode Cloud aren't available, so the real-device numbers come
//  from LAB.md, section "Instruments on a real iPhone".
//
//  © 2026 Bassam S Faraj Jr. All rights reserved.
//

import XCTest

final class PerformanceTests: TNBUITestCase {
    private var options: XCTMeasureOptions {
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        return options
    }

    @MainActor
    func testLaunchTime() {
        measure(metrics: [XCTApplicationLaunchMetric(), XCTApplicationLaunchMetric(waitUntilResponsive: true)],
                options: options) {
            XCUIApplication().launch()
        }
    }

    @MainActor
    func testMemoryAndCPUWhileUsingTheApp() {
        let app = launchApp()
        measure(metrics: [XCTMemoryMetric(application: app), XCTCPUMetric(application: app), XCTClockMetric()],
                options: options) {
            for tab in Self.tabs {
                openTab(tab.name)
            }
            openTab("Launch")
        }
    }

    @MainActor
    func testScrollingTheLaunchScreen() {
        let app = launchApp()
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 10))
        measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
            scroll.swipeUp(velocity: .fast)
            scroll.swipeDown(velocity: .fast)
        }
    }

    /// The countdown redraws every second. Letting it run should cost almost nothing.
    @MainActor
    func testCountdownTickingIsCheap() {
        let app = launchApp()
        measure(metrics: [XCTCPUMetric(application: app), XCTMemoryMetric(application: app)], options: options) {
            Thread.sleep(forTimeInterval: 5)
        }
    }

    /// Saving to disk happens on every action. A burst of check-ins and votes shouldn't stall the screen.
    @MainActor
    func testVotingBurst() {
        launchApp()
        openTab("Orbits")
        let names = ["Going Beyond", "Echo Frequency", "Metasphere", "NovaLatch"]
        measure(metrics: [XCTClockMetric()], options: options) {
            for name in names { button(containing: name).tap() }
        }
    }
}
