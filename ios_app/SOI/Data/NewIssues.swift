import Foundation
import BackgroundTasks
import UserNotifications
import UIKit

/// A notification for each new issue. A few times a day iOS lets the app look at the website's list of
/// issues (issues.json, the one the website builds); when a newer issue is there, it says so once.
/// Notifications start "quiet" (they go to Notification Center without asking); Profile › Widgets, Siri &
/// alerts turns them into banners with the system's own question.
enum NewIssues {
    static let taskID = "in.co.spiritofislam.app.refresh"
    private static let seenKey = "soiLatestSeen"

    private static var defaults: UserDefaults { UserDefaults(suiteName: soiAppGroup) ?? .standard }

    /// as the app starts: remember the newest issue it ships with, and plan the next look
    @MainActor
    static func start(latest: String?) {
        if defaults.string(forKey: seenKey) == nil, let latest { defaults.set(latest, forKey: seenKey) }
        UNUserNotificationCenter.current().delegate = NotificationTaps.shared
        UNUserNotificationCenter.current().requestAuthorization(options: [.provisional, .alert, .sound, .badge]) { _, _ in }
        schedule()
    }

    static func schedule() {
        let r = BGAppRefreshTaskRequest(identifier: taskID)
        r.earliestBeginDate = Date(timeIntervalSinceNow: 6 * 3600)
        try? BGTaskScheduler.shared.submit(r)
    }

    /// the look itself, run by iOS in the background
    static func check() async {
        schedule()
        guard let url = URL(string: "\(SOIConfig.site)/issues.json"),
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let list = j["issues"] as? [[String: Any]],
              let newest = list.compactMap(IssueInfo.init).max(by: { $0.slug < $1.slug }) else { return }
        let seen = defaults.string(forKey: seenKey) ?? ""
        guard newest.slug > seen else { return }
        defaults.set(newest.slug, forKey: seenKey)
        let c = UNMutableNotificationContent()
        c.title = "A new issue of Spirit of Islam"
        c.body = (newest.number.map { "Issue \($0), " } ?? "") + "\(newest.period), is ready to read and listen to."
        c.sound = .default
        c.userInfo = ["url": SOILink.issue(newest.slug).absoluteString]
        let req = UNNotificationRequest(identifier: "issue-\(newest.slug)", content: c, trigger: nil)
        try? await UNUserNotificationCenter.current().add(req)
    }

    /// what the alerts row shows
    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// banners and sounds: the system asks once; after a no, the app's page in Settings
    @MainActor
    static func askForBanners() async -> Bool {
        let s = await status()
        if s == .denied {
            if let u = URL(string: UIApplication.openNotificationSettingsURLString) { _ = await UIApplication.shared.open(u) }
            return false
        }
        return (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }
}

/// Opens the issue when a new-issue notification is tapped, and shows it as a banner while the app is open.
final class NotificationTaps: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationTaps()

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let s = response.notification.request.content.userInfo["url"] as? String, let u = URL(string: s) else { return }
        await AppHub.open(u)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
