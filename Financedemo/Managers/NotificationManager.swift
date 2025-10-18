import SwiftUI
import UserNotifications

class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var isAuthorized = false
    weak var dataManager: BudgetDataManager?

    override init() {
        super.init()
        checkAuthorizationStatus()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                self.isAuthorized = granted
            }
        }
    }

    private func checkAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func scheduleExpenseConfirmation(amount: Double, category: String, at date: Date) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Expense Added ✅"
        content.body = "$\(String(format: "%.2f", amount)) added to \(category)"
        content.sound = .default

        // Calculate time interval from now to the scheduled date
        let timeInterval = date.timeIntervalSinceNow

        // If the date is in the past or very soon (within 1 second), trigger immediately
        let trigger: UNNotificationTrigger
        if timeInterval <= 1 {
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
        } else {
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
        }

        let request = UNNotificationRequest(identifier: "expense-confirmation-\(date.timeIntervalSince1970)", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("⚠️ Failed to schedule expense confirmation notification: \(error.localizedDescription)")
            }
        }
    }

    // Schedule recurring expense notifications
    func scheduleRecurringExpenseNotification(recurringExpense: RecurringExpense) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Expense Added ✅"
        content.body = "$\(String(format: "%.2f", recurringExpense.amount)) added to \(recurringExpense.effectiveCategory.name)"
        content.sound = .default

        // Add custom data to identify this as a recurring expense notification
        content.userInfo = [
            "type": "recurring-expense",
            "recurringExpenseId": recurringExpense.id.uuidString
        ]

        var trigger: UNNotificationTrigger?

        switch recurringExpense.recurrenceType {
        case .singleTime:
            // Schedule for the specific date/time
            if let selectedDate = recurringExpense.selectedDate {
                let timeInterval = selectedDate.timeIntervalSinceNow
                if timeInterval > 0 {
                    trigger = UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
                }
            }

        case .daily:
            // Schedule daily at the selected time
            if let selectedTime = recurringExpense.selectedTime {
                let calendar = Calendar.current
                let components = calendar.dateComponents([.hour, .minute], from: selectedTime)
                var dateComponents = DateComponents()
                dateComponents.hour = components.hour
                dateComponents.minute = components.minute
                trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            }

        case .weekly:
            // Schedule weekly on the selected day at 12:00 PM (noon)
            if let dayOfWeek = recurringExpense.selectedDayOfWeek {
                var dateComponents = DateComponents()
                dateComponents.weekday = dayOfWeek
                dateComponents.hour = 12
                dateComponents.minute = 0
                trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            }

        case .monthly:
            // Schedule monthly on the selected day at 12:00 PM (noon)
            if let dayOfMonth = recurringExpense.selectedDayOfMonth {
                var dateComponents = DateComponents()
                dateComponents.day = dayOfMonth
                dateComponents.hour = 12
                dateComponents.minute = 0
                trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)

                // For days > 28, also schedule for the last day of months that don't have that day
                // This ensures the notification fires even in shorter months
                if dayOfMonth > 28 {
                    // Schedule additional notifications for the last day of shorter months
                    let identifier = "recurring-expense-\(recurringExpense.id.uuidString)"
                    let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger!)
                    UNUserNotificationCenter.current().add(request) { error in
                        if let error = error {
                            print("⚠️ Failed to schedule monthly notification (day \(dayOfMonth)): \(error.localizedDescription)")
                        }
                    }

                    // Create additional notification for last day of February (28/29)
                    if dayOfMonth > 29 {
                        var febComponents = DateComponents()
                        febComponents.month = 2
                        febComponents.day = 28
                        febComponents.hour = 12
                        febComponents.minute = 0
                        let febTrigger = UNCalendarNotificationTrigger(dateMatching: febComponents, repeats: true)
                        let febRequest = UNNotificationRequest(identifier: "\(identifier)-feb28", content: content, trigger: febTrigger)
                        UNUserNotificationCenter.current().add(febRequest) { error in
                            if let error = error {
                                print("⚠️ Failed to schedule February overflow notification: \(error.localizedDescription)")
                            }
                        }
                    }

                    // Create additional notification for months with 30 days (if day is 31)
                    if dayOfMonth == 31 {
                        // April, June, September, November
                        for month in [4, 6, 9, 11] {
                            var monthComponents = DateComponents()
                            monthComponents.month = month
                            monthComponents.day = 30
                            monthComponents.hour = 12
                            monthComponents.minute = 0
                            let monthTrigger = UNCalendarNotificationTrigger(dateMatching: monthComponents, repeats: true)
                            let monthRequest = UNNotificationRequest(identifier: "\(identifier)-month\(month)", content: content, trigger: monthTrigger)
                            UNUserNotificationCenter.current().add(monthRequest) { error in
                                if let error = error {
                                    print("⚠️ Failed to schedule month \(month) overflow notification: \(error.localizedDescription)")
                                }
                            }
                        }
                    }

                    trigger = nil // Already added, don't add again below
                }
            }

        case .yearly:
            // Schedule yearly on the 1st of the selected month at 12:00 PM (noon)
            if let month = recurringExpense.selectedMonthOfYear {
                var dateComponents = DateComponents()
                dateComponents.month = month
                dateComponents.day = 1 // First day of the month
                dateComponents.hour = 12
                dateComponents.minute = 0
                trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            }
        }

        if let trigger = trigger {
            let identifier = "recurring-expense-\(recurringExpense.id.uuidString)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("⚠️ Failed to schedule recurring expense notification: \(error.localizedDescription)")
                    print("⚠️ Recurring expense: \(recurringExpense.id.uuidString)")
                } else {
                    print("✅ Scheduled recurring expense notification: \(recurringExpense.id.uuidString)")
                }
            }
        }
    }

    // Cancel recurring expense notification
    func cancelRecurringExpenseNotification(recurringExpenseId: UUID) {
        let identifier = "recurring-expense-\(recurringExpenseId.uuidString)"

        // Cancel main notification
        var identifiersToRemove = [identifier]

        // Cancel additional notifications for monthly overflow handling
        identifiersToRemove.append("\(identifier)-feb28")
        for month in [4, 6, 9, 11] {
            identifiersToRemove.append("\(identifier)-month\(month)")
        }

        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiersToRemove)
    }


    // Test function to trigger immediate notification
    func sendTestNotification() {
        print("🔔 sendTestNotification called")
        print("🔔 isAuthorized: \(isAuthorized)")

        // First check and request permission if needed
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            print("🔔 Current authorization status: \(settings.authorizationStatus.rawValue)")

            DispatchQueue.main.async {
                if settings.authorizationStatus != .authorized {
                    print("🔔 Requesting permission...")
                    self.requestPermission()
                    return
                }

                print("🔔 Creating test notification...")
                let content = UNMutableNotificationContent()
                content.title = "Test Notification 📱"
                content.body = "Notifications are working! Your budget app is ready."
                content.sound = .default

                // Use immediate trigger (0.1 seconds)
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
                let request = UNNotificationRequest(identifier: "test-notification-\(Date().timeIntervalSince1970)", content: content, trigger: trigger)

                UNUserNotificationCenter.current().add(request) { error in
                    if let error = error {
                        print("🔔 Error scheduling notification: \(error)")
                    } else {
                        print("🔔 Test notification scheduled successfully!")
                    }
                }
            }
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    // This makes notifications show even when app is in foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        print("🔔 Notification will present in foreground!")

        // Check if this is a recurring expense notification
        if let type = notification.request.content.userInfo["type"] as? String,
           type == "recurring-expense",
           let recurringExpenseIdString = notification.request.content.userInfo["recurringExpenseId"] as? String,
           let recurringExpenseId = UUID(uuidString: recurringExpenseIdString) {

            // Process this specific recurring expense
            DispatchQueue.main.async {
                self.processRecurringExpense(withId: recurringExpenseId)
            }
        } else {
            // For other notifications, process all pending recurring expenses
            DispatchQueue.main.async {
                self.dataManager?.processRecurringExpenses()
            }
        }

        // Show notification even when app is open
        completionHandler([.banner, .sound, .badge])
    }

    // Handle notification taps
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        print("🔔 Notification tapped!")

        // Check if this is a recurring expense notification
        if let type = response.notification.request.content.userInfo["type"] as? String,
           type == "recurring-expense",
           let recurringExpenseIdString = response.notification.request.content.userInfo["recurringExpenseId"] as? String,
           let recurringExpenseId = UUID(uuidString: recurringExpenseIdString) {

            // Process this specific recurring expense
            DispatchQueue.main.async {
                self.processRecurringExpense(withId: recurringExpenseId)
            }
        } else {
            // For other notifications, process all pending recurring expenses
            DispatchQueue.main.async {
                self.dataManager?.processRecurringExpenses()
            }
        }

        completionHandler()
    }

    // Process a specific recurring expense by ID
    private func processRecurringExpense(withId id: UUID) {
        guard let dataManager = dataManager else { return }

        // Find the recurring expense
        guard let recurring = dataManager.recurringExpenses.first(where: { $0.id == id }) else {
            print("🔔 Recurring expense not found: \(id)")
            return
        }

        // Check if it should be processed now
        let now = Date()
        guard recurring.shouldProcessOn(date: now) else {
            print("🔔 Recurring expense should not be processed now")
            return
        }

        // Calculate the scheduled date/time for this expense
        let calendar = Calendar.current
        let expenseDate: Date

        switch recurring.recurrenceType {
        case .singleTime:
            expenseDate = recurring.selectedDate ?? now

        case .daily:
            // Use the selected time from today
            if let selectedTime = recurring.selectedTime {
                let timeComponents = calendar.dateComponents([.hour, .minute], from: selectedTime)
                expenseDate = calendar.date(bySettingHour: timeComponents.hour ?? 12, minute: timeComponents.minute ?? 0, second: 0, of: now) ?? now
            } else {
                expenseDate = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now) ?? now
            }

        case .weekly, .monthly, .yearly:
            // Use 12:00 PM today
            expenseDate = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now) ?? now
        }

        // Log the expense with the scheduled timestamp
        // Don't send notification here because the iOS notification already fired
        if let customCategory = recurring.customCategory {
            dataManager.addExpense(recurring.amount, note: recurring.note, customCategory: customCategory, date: expenseDate, recurringExpenseId: recurring.id, sendNotification: false)
        } else if let category = recurring.category {
            dataManager.addExpense(recurring.amount, note: recurring.note, category: category, date: expenseDate, recurringExpenseId: recurring.id, sendNotification: false)
        }

        // Update last processed date
        if let index = dataManager.recurringExpenses.firstIndex(where: { $0.id == recurring.id }) {
            dataManager.recurringExpenses[index].lastProcessedDate = now

            // If single-time, deactivate it
            if recurring.recurrenceType == .singleTime {
                dataManager.recurringExpenses[index].isActive = false
            }

            // Save changes to persist lastProcessedDate and isActive state
            dataManager.saveData()
        }

        // Force UI update
        dataManager.objectWillChange.send()

        print("🔔 Recurring expense processed: \(recurring.amount) to \(recurring.effectiveCategory.name)")
    }
}