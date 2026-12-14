import XCTest
import UIKit

/// Draws the main screens and saves pictures of them. The folder comes from TEST_RUNNER_SHOTS
/// (xcodebuild passes it on as SHOTS); the pictures are also attached to the test results.
final class ScreenshotTests: XCTestCase {
    private var dir: URL?

    override func setUp() {
        continueAfterFailure = true
        if let d = ProcessInfo.processInfo.environment["SHOTS"], !d.isEmpty {
            dir = URL(fileURLWithPath: d)
            try? FileManager.default.createDirectory(at: dir!, withIntermediateDirectories: true)
        }
    }

    private func launch(_ time: String, dark: Bool = false, seed: Bool = true, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SOI_UITEST", "YES", "-SOI_NOW", time, "-SOI_SEED", seed ? "YES" : "NO", "-SOI_DARK", dark ? "YES" : "NO"] + extra
        app.launch()
        XCTAssertTrue(app.staticTexts["Assalamu alaikum"].waitForExistence(timeout: 20))
        sleep(2) // let the photos fade in
        return app
    }

    private func shot(_ name: String) {
        let s = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: s)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        if let dir { try? s.pngRepresentation.write(to: dir.appendingPathComponent("\(name).png")) }
    }

    private var idiom: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    @MainActor func testHomeMorning() {
        let app = launch("2026-12-12T08:30:00")
        shot("\(idiom)-01-home-morning")
        let scroll = app.scrollViews.firstMatch
        for i in 2...7 {
            scroll.swipeUp(velocity: .slow)
            sleep(1)
            shot("\(idiom)-0\(i)-home-scroll")
        }
    }

    @MainActor func testMenu() {
        let app = launch("2026-12-12T13:30:00")
        app.buttons["Menu"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Close menu"].firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        shot("\(idiom)-08-menu")
    }

    @MainActor func testHomeEveningAndNight() {
        _ = launch("2026-12-12T18:40:00", seed: false)
        shot("\(idiom)-09-home-evening")
        let app = launch("2026-12-12T22:30:00", dark: true)
        shot("\(idiom)-10-home-night-dark")
        app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        sleep(1)
        shot("\(idiom)-11-home-night-dark-scroll")
    }

    @MainActor func testLargeText() {
        _ = launch("2026-12-12T08:30:00", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        shot("\(idiom)-12-home-large-text")
    }
}
