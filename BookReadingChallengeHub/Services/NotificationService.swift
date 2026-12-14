import Foundation
import UserNotifications

/// iOS port of src/services/notifications.ts (notifee → UNUserNotificationCenter).
/// Schedules the daily reading reminder and timer-completion notifications,
/// reconciling the set of pending "folio-*" requests on each sync.
enum NotificationService {
    private static let center = UNUserNotificationCenter.current()
    private static let prefix = "folio-"

    /// Request permission; throws if the user has denied notifications.
    static func requestAuthorization() async throws {
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        if !granted {
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .denied {
                throw NotificationError.denied
            }
        }
    }

    enum NotificationError: LocalizedError {
        case denied
        var errorDescription: String? {
            "Notifications are disabled. Enable them in system settings."
        }
    }

    /// Reconcile scheduled notifications with the current settings + timers.
    /// `translate` localizes user-facing strings (Localization.t).
    static func sync(settings: Settings, timers: [String: TimerRecord],
                     translate: @escaping (String) -> String) async {
        let status = await center.notificationSettings().authorizationStatus
        guard status != .denied else {
            await removeAllFolio()
            return
        }

        var desired: [UNNotificationRequest] = []
        let now = Date().timeIntervalSince1970 * 1000

        // Daily reminder (repeating at HH:MM)
        if settings.reminderEnabled {
            let parts = settings.reminderTime.split(separator: ":").compactMap { Int($0) }
            if parts.count == 2 {
                var comps = DateComponents()
                comps.hour = parts[0]
                comps.minute = parts[1]
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                desired.append(request(
                    id: "\(prefix)daily",
                    title: translate("Time to read"),
                    body: "\(settings.dailyMinutes) " + translate("minutes for your next chapter."),
                    sound: settings.sound, trigger: trigger))
            }
        }

        // Timer-completion notifications
        if settings.timerNotifications {
            for (key, timer) in timers {
                guard let deadline = timer.deadline, deadline > now else { continue }
                desired.append(request(
                    id: "\(prefix)timer-\(key)",
                    title: translate("Timer finished"),
                    body: key.contains("break")
                        ? translate("Your reading break is complete.")
                        : translate("Your reading time is complete. Add your pages to the journal."),
                    sound: settings.sound, trigger: dateTrigger(atEpochMs: deadline)))

                if key == "session", let nextBreak = timer.nextBreak, nextBreak < timer.duration {
                    let at = deadline - (timer.duration - nextBreak) * 1000
                    if at > now {
                        desired.append(request(
                            id: "\(prefix)break-reminder",
                            title: translate("Time for a reading break."),
                            body: translate("Rest your eyes and relax"),
                            sound: settings.sound, trigger: dateTrigger(atEpochMs: at)))
                    }
                }
            }
        }

        // Remove stale folio-* requests, then (re)add the desired ones.
        let desiredIds = Set(desired.map(\.identifier))
        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(prefix) && !desiredIds.contains($0) }
        if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }

        for req in desired {
            try? await center.add(req)
        }
    }

    static func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    // MARK: - Helpers

    private static func removeAllFolio() async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        if !ids.isEmpty { center.removePendingNotificationRequests(withIdentifiers: ids) }
    }

    private static func request(id: String, title: String, body: String,
                                sound: Bool, trigger: UNNotificationTrigger) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = sound ? .default : nil
        return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
    }

    private static func dateTrigger(atEpochMs ms: Double) -> UNCalendarNotificationTrigger {
        let date = Date(timeIntervalSince1970: ms / 1000)
        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: date)
        return UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
    }
}
