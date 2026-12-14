import XCTest
import UIKit

/// The App Store screenshots: the 6.9-inch iPhone and the 13-inch iPad (in landscape), with the status
/// bar set to 9:41 by the workflow. They run only when the workflow asks (TEST_RUNNER_APPSTORE=1), so the
/// usual test runs stay quick. Real nature photos only, the same morning on every run.
final class AppStoreShots: XCTestCase {
    private var dir: URL?
    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUpWithError() throws {
        let env = ProcessInfo.processInfo.environment
        try XCTSkipUnless(env["APPSTORE"] == "1", "App Store screenshots are taken only on request")
        continueAfterFailure = true
        if let d = env["SHOTS"], !d.isEmpty {
            dir = URL(fileURLWithPath: d)
            try? FileManager.default.createDirectory(at: dir!, withIntermediateDirectories: true)
        }
        XCUIDevice.shared.orientation = pad ? .landscapeLeft : .portrait
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(dark: Bool = false, time: String = "2026-12-12T08:30:00", _ extra: [String], waitFor: (XCUIApplication) -> XCUIElement) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SOI_UITEST", "YES", "-SOI_NOW", time, "-SOI_SEED", "YES", "-SOI_DARK", dark ? "YES" : "NO"] + extra
        app.launch()
        XCTAssertTrue(waitFor(app).waitForExistence(timeout: 25))
        sleep(3) // let the photos fade in
        return app
    }

    private func shot(_ n: Int, _ name: String) {
        let s = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: s)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        let file = "appstore-\(pad ? "ipad-13" : "iphone-6.9")-0\(n)-\(name).png"
        if let dir { try? s.pngRepresentation.write(to: dir.appendingPathComponent(file)) }
    }

    @MainActor func testAppStoreSet() {
        _ = launch(["-SOI_PLAYING", "YES"], waitFor: { $0.staticTexts["Assalamu alaikum"] })
        shot(1, "home")
        _ = launch(["-SOI_OPEN", "issue"], waitFor: { $0.buttons["Read & Listen"].firstMatch })
        shot(2, "issue")
        _ = launch(["-SOI_PLAYING", "YES", "-SOI_OPEN", "article"], waitFor: { $0.buttons["Read & Listen"].firstMatch })
        shot(3, "read-along")
        _ = launch(["-SOI_PLAYING", "YES", "-SOI_OPEN", "player"], waitFor: { $0.buttons["Close the player"].firstMatch })
        shot(4, "player")
        _ = launch(["-SOI_OPEN", "quotes"], waitFor: { $0.navigationBars["Quotes"].firstMatch })
        shot(5, "quotes")
        _ = launch(["-SOI_PLAYING", "YES", "-SOI_ACCOUNT", "YES", "-SOI_OPEN", "widgets"],
                   waitFor: { $0.staticTexts["On your Home Screen, Lock Screen and with Siri"].firstMatch })
        shot(6, "widgets")
        _ = launch(["-SOI_OPEN", "archive"], waitFor: { $0.navigationBars["Archive"].firstMatch })
        shot(7, "archive")
        _ = launch(dark: true, time: "2026-12-12T22:30:00", ["-SOI_PLAYING", "YES", "-SOI_OPEN", "article"], waitFor: { $0.buttons["Read & Listen"].firstMatch })
        shot(8, "night-reading")
    }
}
