import Foundation

// MARK: - Recurring Expense Models
enum RecurrenceType: String, CaseIterable, Codable {
    case singleTime = "Single-time"
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
    case yearly = "Yearly"

    var icon: String {
        switch self {
        case .singleTime:
            return "1.circle.fill"
        case .daily:
            return "calendar.circle.fill"
        case .weekly:
            return "calendar.badge.clock"
        case .monthly:
            return "calendar"
        case .yearly:
            return "calendar.badge.plus"
        }
    }

    var description: String {
        switch self {
        case .singleTime:
            return "One-time expense"
        case .daily:
            return "Repeats every day"
        case .weekly:
            return "Repeats every week"
        case .monthly:
            return "Repeats every month"
        case .yearly:
            return "Repeats every year"
        }
    }

    var displayText: String {
        switch self {
        case .singleTime:
            return "One-time"
        case .daily:
            return "Daily"
        case .weekly:
            return "Weekly"
        case .monthly:
            return "Monthly"
        case .yearly:
            return "Yearly"
        }
    }
}

struct RecurringExpense: Identifiable, Codable {
    let id = UUID()
    let amount: Double
    let note: String
    let category: ExpenseCategory?
    let customCategory: CustomCategory?
    let recurrenceType: RecurrenceType
    let startDate: Date
    let createdDate: Date
    var isActive: Bool
    var lastProcessedDate: Date?

    // Specific scheduling details
    let selectedDate: Date? // For single-time (specific date)
    let selectedTime: Date? // For daily (specific time of day)
    let selectedDayOfWeek: Int? // For weekly (1=Sunday, 7=Saturday)
    let selectedDayOfMonth: Int? // For monthly (1-31)
    let selectedMonthOfYear: Int? // For yearly (1-12)

    init(amount: Double, note: String, category: ExpenseCategory? = nil, customCategory: CustomCategory? = nil, recurrenceType: RecurrenceType, startDate: Date = Date(), selectedDate: Date? = nil, selectedTime: Date? = nil, selectedDayOfWeek: Int? = nil, selectedDayOfMonth: Int? = nil, selectedMonthOfYear: Int? = nil) {
        self.amount = amount
        self.note = note
        self.category = category
        self.customCategory = customCategory
        self.recurrenceType = recurrenceType
        self.startDate = startDate
        self.createdDate = Date()
        self.isActive = true
        self.lastProcessedDate = nil
        self.selectedDate = selectedDate
        self.selectedTime = selectedTime
        self.selectedDayOfWeek = selectedDayOfWeek
        self.selectedDayOfMonth = selectedDayOfMonth
        self.selectedMonthOfYear = selectedMonthOfYear
    }

    var effectiveCategory: CustomCategory {
        return customCategory ?? CustomCategory.fromExpenseCategory(category ?? .other)
    }

    // Calculate next occurrence date
    func nextOccurrenceAfter(date: Date) -> Date? {
        guard isActive else { return nil }

        let calendar = Calendar.current
        let baseDate = lastProcessedDate ?? startDate

        switch recurrenceType {
        case .singleTime:
            return lastProcessedDate == nil ? startDate : nil
        case .daily:
            return calendar.date(byAdding: .day, value: 1, to: baseDate)
        case .weekly:
            return calendar.date(byAdding: .weekOfYear, value: 1, to: baseDate)
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: baseDate)
        case .yearly:
            return calendar.date(byAdding: .year, value: 1, to: baseDate)
        }
    }

    // Check if expense should be processed on a given date
    func shouldProcessOn(date: Date) -> Bool {
        guard isActive else { return false }

        let calendar = Calendar.current

        switch recurrenceType {
        case .singleTime:
            // For single-time, check if it matches the selected date (or today if none specified)
            if let targetDate = selectedDate {
                return lastProcessedDate == nil && calendar.isDate(date, inSameDayAs: targetDate)
            }
            return lastProcessedDate == nil && calendar.isDate(date, inSameDayAs: startDate)

        case .daily:
            // For daily, check if we haven't processed today yet
            // Notification system handles timing
            if let lastProcessed = lastProcessedDate {
                // Already processed today, don't process again
                if calendar.isDate(date, inSameDayAs: lastProcessed) {
                    return false
                }
            }

            // Check if today is on or after the start date
            return calendar.isDate(date, inSameDayAs: startDate) || date > startDate

        case .weekly:
            // For weekly, check if today matches the selected day of week
            // Notification system handles timing (12:00 PM)
            if let targetDayOfWeek = selectedDayOfWeek {
                let currentDayOfWeek = calendar.component(.weekday, from: date)
                if currentDayOfWeek != targetDayOfWeek {
                    return false // Not the right day of week
                }
            }
            // Check if we haven't processed this week yet
            if let lastProcessed = lastProcessedDate {
                if calendar.isDate(date, equalTo: lastProcessed, toGranularity: .weekOfYear) {
                    return false
                }
            }
            // Check if date is after start date
            return date >= startDate

        case .monthly:
            // For monthly, check if today matches the selected day of month
            // Notification system handles timing (12:00 PM)
            if let targetDayOfMonth = selectedDayOfMonth {
                let currentDayOfMonth = calendar.component(.day, from: date)
                let daysInMonth = calendar.range(of: .day, in: .month, for: date)?.count ?? 30

                // Handle months with fewer days (e.g., Feb 30 -> Feb 28/29, April 31 -> April 30)
                if targetDayOfMonth > daysInMonth {
                    // Log on last day of month if target day doesn't exist
                    if currentDayOfMonth != daysInMonth {
                        return false
                    }
                } else if currentDayOfMonth != targetDayOfMonth {
                    return false // Not the right day of month
                }
            }
            // Check if we haven't processed this month yet
            if let lastProcessed = lastProcessedDate {
                if calendar.isDate(date, equalTo: lastProcessed, toGranularity: .month) {
                    return false
                }
            }
            // Check if date is after start date
            return date >= startDate

        case .yearly:
            // For yearly, check if today matches the 1st of the selected month
            // Notification system handles timing (12:00 PM)
            if let targetMonth = selectedMonthOfYear {
                let currentMonth = calendar.component(.month, from: date)
                let currentDay = calendar.component(.day, from: date)
                if currentMonth != targetMonth || currentDay != 1 {
                    return false // Not the right month or not the 1st day
                }
            }
            // Check if we haven't processed this year yet
            if let lastProcessed = lastProcessedDate {
                if calendar.isDate(date, equalTo: lastProcessed, toGranularity: .year) {
                    return false
                }
            }
            // Check if date is after start date
            return date >= startDate
        }
    }
}