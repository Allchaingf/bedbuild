import Foundation
import UserNotifications
import Combine

// MARK: - Real UNUserNotificationCenter wrapper (singleton).

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    @Published var authorized = false

    private let center = UNUserNotificationCenter.current()

    init() { refreshStatus() }

    func refreshStatus() {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    func requestAuthorization(_ completion: @escaping (Bool) -> Void) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion(granted)
            }
        }
    }

    /// Schedule a real calendar notification for a reminder. Returns the id used.
    @discardableResult
    func schedule(_ reminder: Reminder) -> String {
        let id = reminder.notificationId.isEmpty ? UUID().uuidString : reminder.notificationId
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = reminder.type.label
        content.body = reminder.note.isEmpty ? reminder.type.detail : reminder.note
        content.sound = .default

        var fire = reminder.date
        if fire < Date() {
            // Past date -> bump a day so the trigger still fires.
            fire = Calendar.current.date(byAdding: .day, value: 1, to: fire) ?? Date().addingTimeInterval(60)
        }
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
        return id
    }

    func cancel(identifier: String) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }
}
