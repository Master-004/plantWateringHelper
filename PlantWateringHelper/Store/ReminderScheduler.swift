import Foundation
import Observation
import UserNotifications

/// Turns `ReminderPlanner` output into local notifications, and routes a tapped
/// notification to the House tab (SPEC §6.3).
@MainActor
@Observable
final class ReminderScheduler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderScheduler()

    private(set) var authorization: UNAuthorizationStatus = .notDetermined
    /// What's actually queued in iOS, for the debug list in Settings.
    private(set) var pending: [(id: String, fireDate: Date, body: String)] = []
    /// Bumped when the user taps a reminder; MainTabView switches to House.
    private(set) var openHouseRequests = 0

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    func refreshAuthorization() async {
        authorization = await center.notificationSettings().authorizationStatus
    }

    /// Asked once, after the user has at least one plant (never at launch for a new user).
    func requestPermissionIfNeeded() async {
        await refreshAuthorization()
        guard authorization == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        await refreshAuthorization()
    }

    /// Replaces every pending `reminder-…` notification with the given plan.
    func apply(_ plan: [PlannedReminder]) async {
        let existing = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(ReminderPlanner.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: existing)

        await refreshAuthorization()
        if authorization == .authorized || authorization == .provisional {
            for reminder in plan {
                let content = UNMutableNotificationContent()
                content.title = "Time to check your plants"
                content.body = reminder.body
                content.sound = .default
                content.threadIdentifier = "watering"
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
            }
        }
        await refreshPending()
    }

    func refreshPending() async {
        let requests = await center.pendingNotificationRequests()
        pending = requests
            .filter { $0.identifier.hasPrefix(ReminderPlanner.idPrefix) }
            .compactMap { request in
                guard let trigger = request.trigger as? UNCalendarNotificationTrigger,
                      let date = trigger.nextTriggerDate() else { return nil }
                return (request.identifier, date, request.content.body)
            }
            .sorted { $0.fireDate < $1.fireDate }
    }

    // MARK: UNUserNotificationCenterDelegate

    /// Show the banner even if the app is open.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    /// Tapping a reminder opens the House tab.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        await MainActor.run { openHouseRequests += 1 }
    }
}
