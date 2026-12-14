import XCTest

/// End-to-end checks on a simulator. Runs in the HelloWorld scheme (scripts/test.sh ui).
final class HelloWorldUITests: XCTestCase {
    @MainActor
    func testGreetingShows() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["greeting"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTippingCountsAndResets() {
        let app = launch()
        let button = app.buttons["tipButton"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))

        button.tap()
        button.tap()
        // The label is localized; the number in it is not.
        XCTAssertTrue(app.staticTexts["tipCount"].label.hasSuffix("2"))

        app.buttons["resetButton"].tap()
        XCTAssertTrue(app.staticTexts["tipCount"].label.hasSuffix("0"))
    }

    @MainActor
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        // Tests run in English whatever language the simulator was left in.
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }
}
