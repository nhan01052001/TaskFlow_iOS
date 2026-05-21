import Foundation
import UserNotifications

@MainActor
class NotificationHelper {
    static let shared = NotificationHelper()

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func scheduleNotification(for task: Task, offsetMinutes: Int) {
        guard !task.isCompleted, !task.timeStr.isEmpty else { return }

        let parts = task.timeStr.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return }

        var components = Calendar.current.dateComponents([.year, .month, .day], from: task.dueDate)
        components.hour = parts[0]
        components.minute = parts[1]

        guard var fireDate = Calendar.current.date(from: components) else { return }
        fireDate = fireDate.addingTimeInterval(-Double(offsetMinutes) * 60)

        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = task.title
        content.body = "[\(task.category)] • \(task.priority)"
        content.sound = .default
        if !task.notes.isEmpty {
            content.subtitle = task.notes
        }

        let triggerComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)
        let request = UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { _ in }
    }

    func cancelNotification(for taskId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [taskId.uuidString])
    }

    func rescheduleAll(tasks: [Task], offsetMinutes: Int) {
        tasks.forEach { cancelNotification(for: $0.id) }
        tasks.filter { !$0.isCompleted }.forEach { scheduleNotification(for: $0, offsetMinutes: offsetMinutes) }
    }
}
