import UserNotifications
import SwiftUI

class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published var isAuthorized = false

    private let notificationMessages = [
        "How was today? 👋",
        "Quick check — how are you feeling?",
        "One tap. How did today treat you?",
        "Your daily check-in is waiting.",
        "How's your mood today?",
        "Take 30 seconds for yourself. ✨",
        "How are you doing today?",
        "Check in with yourself."
    ]

    @AppStorage("lastNotificationIndex") private var lastNotificationIndex = -1

    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            await MainActor.run { isAuthorized = granted }
            return granted
        } catch {
            return false
        }
    }

    func checkAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run {
            isAuthorized = settings.authorizationStatus == .authorized
        }
    }

    func scheduleDailyReminder(hour: Int, minute: Int) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dailyReminder"])

        let content = UNMutableNotificationContent()
        content.title = "Check"
        content.body = nextNotificationMessage()
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "dailyReminder", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }

    func cancelDailyReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["dailyReminder"])
    }

    func rescheduleAfterCheckIn(hour: Int, minute: Int) {
        cancelDailyReminder()
        scheduleDailyReminder(hour: hour, minute: minute)
    }

    private func nextNotificationMessage() -> String {
        var nextIndex = lastNotificationIndex + 1
        if nextIndex >= notificationMessages.count {
            nextIndex = 0
        }
        // Avoid repeating
        if nextIndex == lastNotificationIndex && notificationMessages.count > 1 {
            nextIndex = (nextIndex + 1) % notificationMessages.count
        }
        lastNotificationIndex = nextIndex
        return notificationMessages[nextIndex]
    }
}
