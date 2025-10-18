import SwiftUI

// MARK: - Recurring Transaction Detail View
struct RecurringTransactionDetailView: View {
    let recurringExpense: RecurringExpense
    @ObservedObject var dataManager: BudgetDataManager
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false

    // Edit state
    @State private var editedAmount = ""
    @State private var editedNote = ""
    @State private var editedRecurrenceType: RecurrenceType = .daily
    @State private var editedDayOfWeek = 1
    @State private var editedDayOfMonth = 1
    @State private var editedMonthOfYear = 1
    @State private var editedTime = Date()
    @State private var showingCustomNumberPad = false

    // Get past logged expenses from this recurring
    var pastLoggedExpenses: [Expense] {
        dataManager.expenses.filter { expense in
            expense.recurringExpenseId == recurringExpense.id
        }.sorted { $0.date > $1.date }
    }

    // Calculate total amount spent
    var totalSpent: Double {
        pastLoggedExpenses.reduce(0) { $0 + $1.amount }
    }

    // Calculate next occurrence date
    var nextOccurrence: Date? {
        recurringExpense.nextOccurrenceAfter(date: Date())
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.colBackground.ignoresSafeArea(.all)

                ScrollView {
                    VStack(spacing: 25) {
                        // Header - Icon, Amount, Name
                        VStack(spacing: 15) {
                            Image(systemName: recurringExpense.effectiveCategory.icon)
                                .font(.system(size: 60))
                                .foregroundColor(recurringExpense.effectiveCategory.color)

                            if isEditing {
                                // Editable Amount
                                Button(action: {
                                    showingCustomNumberPad = true
                                }) {
                                    HStack {
                                        Text("$")
                                            .font(.largeTitle)
                                            .fontWeight(.bold)
                                            .foregroundColor(.colSecondaryText)

                                        Text(editedAmount.isEmpty ? "0.00" : editedAmount)
                                            .font(.largeTitle)
                                            .fontWeight(.bold)
                                            .foregroundColor(.colPrimaryText)
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.colInputBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(Color.colAccent.opacity(0.3), lineWidth: 2)
                                            )
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())

                                // Editable Note
                                TextField("Note (optional)", text: $editedNote)
                                    .font(.title3)
                                    .foregroundColor(.colInputText)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.colInputBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(Color.colAccent.opacity(0.3), lineWidth: 2)
                                            )
                                    )
                                    .padding(.horizontal)
                            } else {
                                Text(recurringExpense.amount.formattedCurrency())
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundColor(.colPrimaryText)

                                if !recurringExpense.note.isEmpty {
                                    Text(recurringExpense.note)
                                        .font(.title3)
                                        .foregroundColor(.colPrimaryText)
                                }
                            }

                            // Active/Paused Badge
                            HStack(spacing: 8) {
                                Image(systemName: recurringExpense.isActive ? "checkmark.circle.fill" : "pause.circle.fill")
                                    .foregroundColor(.colOnAccent)
                                Text(recurringExpense.isActive ? "Active" : "Paused")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.colOnAccent)
                            }
                            .font(.subheadline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(recurringExpense.isActive ? Color.green : Color.orange)
                            )
                        }
                        .padding(.top, 20)

                        // Details Card
                        VStack(alignment: .leading, spacing: 20) {
                            RecurringDetailRow(label: "Category", value: recurringExpense.effectiveCategory.name, icon: "tag.fill", color: recurringExpense.effectiveCategory.color)

                            RecurringDetailRow(label: "Recurrence", value: recurringExpense.recurrenceType.displayText, icon: recurringExpense.recurrenceType.icon, color: .colAccent)

                            RecurringDetailRow(label: "Schedule", value: formatSchedule(), icon: "calendar", color: .colAccent)

                            if let next = nextOccurrence {
                                RecurringDetailRow(label: "Next Occurrence", value: formatDate(next), icon: "clock.fill", color: .colAccent)
                            }

                            Divider()

                            // Stats
                            RecurringDetailRow(label: "Total Spent", value: totalSpent.formattedCurrency(), icon: "dollarsign.circle.fill", color: .green)

                            RecurringDetailRow(label: "Times Logged", value: "\(pastLoggedExpenses.count)", icon: "number.circle.fill", color: .blue)
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.colCardBackground)
                                .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                        )
                        .padding(.horizontal)

                        // Past Logged Expenses
                        if !pastLoggedExpenses.isEmpty {
                            VStack(alignment: .leading, spacing: 15) {
                                Text("Past Logged Expenses")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.colPrimaryText)
                                    .padding(.horizontal)

                                LazyVStack(spacing: 12) {
                                    ForEach(pastLoggedExpenses) { expense in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(formatDate(expense.date))
                                                    .font(.subheadline)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(.colPrimaryText)

                                                if !expense.note.isEmpty {
                                                    Text(expense.note)
                                                        .font(.caption)
                                                        .foregroundColor(.colSecondaryText)
                                                }
                                            }

                                            Spacer()

                                            Text(expense.amount.formattedCurrency())
                                                .font(.headline)
                                                .fontWeight(.bold)
                                                .foregroundColor(.colPrimaryText)
                                        }
                                        .padding()
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color.colCardBackground)
                                                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                                        )
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }

                        // Bottom spacing
                        Color.clear.frame(height: 20)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.colBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.colAccent)
                    }
                }

                ToolbarItem(placement: .principal) {
                    Text("Recurring Details")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isEditing.toggle()
                        }
                    }) {
                        ZStack {
                            if isEditing {
                                Circle()
                                    .fill(Color.colAccent.opacity(0.2))
                                    .frame(width: 36, height: 36)
                            }

                            Image(systemName: isEditing ? "checkmark" : "pencil")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.colAccent)
                        }
                    }
                }
            }
        }
    }

    private func formatSchedule() -> String {
        switch recurringExpense.recurrenceType {
        case .daily:
            if let time = recurringExpense.selectedTime {
                return "Daily at \(formatTime(time))"
            }
            return "Daily"
        case .weekly:
            if let dayOfWeek = recurringExpense.selectedDayOfWeek {
                return "Every \(formatDayOfWeek(dayOfWeek))"
            }
            return "Weekly"
        case .monthly:
            if let dayOfMonth = recurringExpense.selectedDayOfMonth {
                return "Every \(formatDayOfMonth(dayOfMonth)) of the month"
            }
            return "Monthly"
        case .yearly:
            if let month = recurringExpense.selectedMonthOfYear {
                return "Every \(formatMonth(month))"
            }
            return "Yearly"
        case .singleTime:
            return "One-time"
        }
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    private func formatDayOfWeek(_ dayOfWeek: Int) -> String {
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        return days[dayOfWeek - 1]
    }

    private func formatDayOfMonth(_ day: Int) -> String {
        let suffix: String
        switch day {
        case 1, 21, 31: suffix = "st"
        case 2, 22: suffix = "nd"
        case 3, 23: suffix = "rd"
        default: suffix = "th"
        }
        return "\(day)\(suffix)"
    }

    private func formatMonth(_ month: Int) -> String {
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
        return months[month - 1]
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Recurring Detail Row Component
struct RecurringDetailRow: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.colSecondaryText)

                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.colPrimaryText)
            }

            Spacer()
        }
    }
}
