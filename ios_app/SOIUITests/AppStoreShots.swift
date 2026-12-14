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

    /// opens the app on one screen and waits for it to settle. No questions to the screen: a long
    /// article in landscape on iPad takes too long to describe, and a picture needs none.
    private func open(dark: Bool = false, time: String = "2026-12-12T08:30:00", _ extra: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-SOI_UITEST", "YES", "-SOI_NOW", time, "-SOI_SEED", "YES", "-SOI_DARK", dark ? "YES" : "NO"] + extra
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 25))
        sleep(8) // the content loads, the photos fade in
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
        open([])
        shot(1, "home")
        open(["-SOI_OPEN", "issue"])
        shot(2, "issue")
        open(["-SOI_PLAYING", "YES", "-SOI_OPEN", "article"])
        shot(3, "read-along")
        open(["-SOI_PLAYING", "YES", "-SOI_OPEN", "player"])
        shot(4, "player")
        open(["-SOI_OPEN", "quotes"])
        shot(5, "quotes")
        open(["-SOI_PLAYING", "YES", "-SOI_ACCOUNT", "YES", "-SOI_OPEN", "widgets"])
        shot(6, "widgets")
        open(["-SOI_OPEN", "archive"])
        shot(7, "archive")
        open(dark: true, time: "2026-12-12T22:30:00", ["-SOI_PLAYING", "YES", "-SOI_OPEN", "article"])
        shot(8, "night-reading")
    }
}
