//
//  RosaryUITests.swift
//  RosaryUITests
//
//  Smoke tests for the main flows. Set SCREENSHOT_DIR in the test
//  environment to also write PNGs of each screen.
//

import XCTest

final class RosaryUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func snap(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    @MainActor
    func testPrayRosaryFlow() throws {
        let app = XCUIApplication()
        app.launch()

        app.buttons["Pray the Rosary, The \(currentMysteryName()) Mysteries"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Step 1/80"].waitForExistence(timeout: 5))
        snap("reader-step1")

        let next = button(app, "Next step")
        for _ in 0..<4 { next.tap() }
        XCTAssertTrue(app.staticTexts["Step 5/80"].waitForExistence(timeout: 2))
        snap("reader-step5")
        for _ in 0..<4 { next.tap() }
        snap("reader-mystery")
    }

    @MainActor
    func testLibrarySinglePrayer() throws {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Library"].tap()
        snap("library")
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Memorare'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Listen"].waitForExistence(timeout: 5))
        snap("single")
    }

    @MainActor
    func testComposeRosary() throws {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["My Prayers"].tap()
        snap("mine-empty")
        app.buttons["New prayer"].tap()
        XCTAssertTrue(app.staticTexts["What would you like to create?"].waitForExistence(timeout: 5))
        snap("compose-kind")

        app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'Custom rosary'")).firstMatch.tap()
        let title = app.textFields["Title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.typeText("Family Rosary")
        app.toolbars.buttons["Done"].firstMatch.tap()
        snap("compose-empty")

        // Validation: try to create without prayers.
        app.navigationBars.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["Add at least one prayer"].waitForExistence(timeout: 2))

        button(app, "+ Opening").tap()
        button(app, "Add prayers").tap()
        XCTAssertTrue(app.navigationBars["Add prayers"].waitForExistence(timeout: 5))
        button(app, "Marian").tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hail, Holy Queen'")).firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Memorare'")).firstMatch.tap()
        snap("picker")
        button(app, "Add 2 prayers").tap()
        snap("compose-filled")

        app.navigationBars.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["Family Rosary"].waitForExistence(timeout: 5))
        snap("mine-list")
    }

    /// Buttons styled with `.textCase(.uppercase)` expose uppercased labels.
    private func button(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
    }

    private func currentMysteryName() -> String {
        switch Calendar.current.component(.weekday, from: Date()) {
        case 2, 7: return "Joyful"
        case 3, 6: return "Sorrowful"
        case 5: return "Luminous"
        default: return "Glorious"
        }
    }
}
