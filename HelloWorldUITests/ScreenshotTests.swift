import XCTest

/// Takes the App Store screenshots. scripts/screenshots.sh runs it once per simulator and
/// language, with SCREENSHOT_DIR, SCREENSHOT_LANG and SCREENSHOT_SCENES. Each `save("NN-Scene")`
/// writes NN-Scene.png there: add one step per screen the App Store page should show, in order.
final class ScreenshotTests: XCTestCase {
    private var outputDirectory: URL {
        let path = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] ?? NSTemporaryDirectory()
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private var language: String {
        ProcessInfo.processInfo.environment["SCREENSHOT_LANG"] ?? "en"
    }

    /// Scenes to take, from SCREENSHOT_SCENES (comma-separated), or all.
    private var scenes: Set<String>? {
        guard let value = ProcessInfo.processInfo.environment["SCREENSHOT_SCENES"], !value.isEmpty else {
            return nil
        }
        return Set(value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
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

    /// Writes the screen as NN-Scene.png into the output folder (the simulator shares the
    /// Mac's file system), and attaches it to the test result too.
    @MainActor
    private func save(_ name: String) throws {
        if let scenes, !scenes.contains(name), !scenes.contains(String(name.dropFirst(3))) {
            return
        }
        sleep(1)
        let screenshot = XCUIScreen.main.screenshot()
        try screenshot.pngRepresentation.write(to: outputDirectory.appendingPathComponent("\(name).png"))
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
