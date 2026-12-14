import XCTest

/// Takes the App Store screenshots. scripts/screenshots.sh runs it once per simulator and
/// language, with SCREENSHOT_DIR, SCREENSHOT_PREFIX and SCREENSHOT_LANG. Each `save("NN-Scene")`
/// writes <prefix>NN-Scene.png there: add one step per screen the App Store page should show, in order.
final class ScreenshotTests: XCTestCase {
    private var outputDirectory: URL {
        let path = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] ?? NSTemporaryDirectory()
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private var language: String {
        ProcessInfo.processInfo.environment["SCREENSHOT_LANG"] ?? "en"
    }

    /// File name prefix, such as "iphone-".
    private var prefix: String {
        ProcessInfo.processInfo.environment["SCREENSHOT_PREFIX"] ?? ""
    }

    @MainActor
    func testScreenshots() throws {
        continueAfterFailure = false
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

        let app = launch()
        XCTAssertTrue(app.staticTexts["greeting"].waitForExistence(timeout: 30))
        try save("01-Hello")

        let button = app.buttons["tipButton"]
        for _ in 0..<3 {
            button.tap()
        }
        try save("02-Tipped")
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))",
            "-AppleLocale", language.replacingOccurrences(of: "-", with: "_"),
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"
        ]
        app.launch()
        return app
    }

    /// Writes the screen as <prefix>NN-Scene.png into the output folder (the simulator shares
    /// the Mac's file system), and attaches it to the test result too.
    @MainActor
    private func save(_ name: String) throws {
        sleep(1)
        let screenshot = XCUIScreen.main.screenshot()
        try screenshot.pngRepresentation.write(to: outputDirectory.appendingPathComponent("\(prefix)\(name).png"))
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
