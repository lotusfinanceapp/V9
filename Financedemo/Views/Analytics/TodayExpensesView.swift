import SwiftUI

// MARK: - Today's Expenses Popup View
struct TodayExpensesView: View {
    let expenses: [Expense]
    @ObservedObject var dataManager: BudgetDataManager
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedExpenseForDetail: Expense? = nil
    @State private var showingTransactionDetail = false
    @State private var selectedCardID: String? = nil
    @State private var selectedCategoryForDetail: CustomCategory? = nil
    @State private var showingCategoryDetail = false
    @State private var showingCalendarView = false

    // MARK: - Insights Calculations
    private var todaySpent: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    private var yesterdaySpent: Double {
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let yesterdayExpenses = dataManager.expenses.filter {
            calendar.isDate($0.date, inSameDayAs: yesterday)
        }
        return yesterdayExpenses.reduce(0) { $0 + $1.amount }
    }

    private var yesterdayDifference: Double {
        return todaySpent - yesterdaySpent
    }

    private var upcomingRecurringExpenses: [RecurringExpense] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // Get active recurring expenses and their next occurrence dates
        return dataManager.recurringExpenses
            .filter { $0.isActive }
            .compactMap { recurring -> (recurring: RecurringExpense, nextDate: Date)? in
                if let nextDate = recurring.nextOccurrenceAfter(date: today) {
                    return (recurring, nextDate)
                }
                return nil
            }
            .filter { $0.nextDate < calendar.date(byAdding: .day, value: 7, to: today)! }
            .sorted { $0.nextDate < $1.nextDate }
            .prefix(3)
            .map { $0.recurring }
    }

    private var dailyBudget: Double {
        guard let budget = dataManager.budget else { return 0 }
        switch budget.period {
        case .daily:
            return budget.amount
        case .weekly:
            return budget.amount / 7
        case .monthly:
            return budget.amount / 30
        case .yearly:
            return budget.amount / 365
        }
    }

    private var trendValue: String {
        // Calculate yesterday's spending for comparison
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let yesterdayExpenses = dataManager.expenses.filter {
            calendar.isDate($0.date, inSameDayAs: yesterday)
        }
        let yesterdaySpent = yesterdayExpenses.reduce(0) { $0 + $1.amount }

        let difference = todaySpent - yesterdaySpent
        let prefix = difference >= 0 ? "+" : "-"
        return "\(prefix)\(abs(difference).formattedCurrency())"
    }

    private var trendSubtitle: String {
        return "Vs yesterday"
    }

    private var topCategoryValue: String {
        guard !expenses.isEmpty else { return "$0" }

        let categoryTotals = Dictionary(grouping: expenses, by: { $0.effectiveCategory.name })
            .mapValues { $0.reduce(0) { $0 + $1.amount } }

        if let topCategory = categoryTotals.max(by: { $0.value < $1.value }) {
            return topCategory.value.formattedCurrency()
        }
        return "$0"
    }

    private var topCategorySubtitle: String {
        guard !expenses.isEmpty else { return "No expenses" }

        let categoryTotals = Dictionary(grouping: expenses, by: { $0.effectiveCategory.name })
            .mapValues { $0.reduce(0) { $0 + $1.amount } }

        if let topCategory = categoryTotals.max(by: { $0.value < $1.value }) {
            return topCategory.key
        }
        return "No data"
    }

    private var biggestPurchaseValue: String {
        guard !expenses.isEmpty else { return "$0" }

        if let biggestExpense = expenses.max(by: { $0.amount < $1.amount }) {
            return biggestExpense.amount.formattedCurrency()
        }
        return "$0"
    }

    private var biggestPurchaseSubtitle: String {
        guard !expenses.isEmpty else { return "No purchases" }

        if let biggestExpense = expenses.max(by: { $0.amount < $1.amount }) {
            let note = biggestExpense.note.isEmpty ? "No description" : biggestExpense.note
            return note.count > 20 ? String(note.prefix(20)) + "..." : note
        }
        return "No data"
    }

    private var streakValue: String {
        let isUnderBudget = todaySpent <= dailyBudget
        let streak = isUnderBudget ? calculateUnderBudgetStreak() : calculateOverBudgetStreak()
        return "\(streak) day\(streak == 1 ? "" : "s")"
    }

    private var streakSubtitle: String {
        let isUnderBudget = todaySpent <= dailyBudget
        return isUnderBudget ? "Under budget" : "Over budget"
    }

    private func calculateUnderBudgetStreak() -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        var currentDate = today

        // Check today first
        let todayExpenses = dataManager.expenses.filter {
            calendar.isDate($0.date, inSameDayAs: currentDate)
        }
        let todayTotal = todayExpenses.reduce(0) { $0 + $1.amount }

        if todayTotal <= dailyBudget {
            streak += 1
        } else {
            return 0
        }

        // Check previous days
        for _ in 1...6 { // Check up to 7 days total
            currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate) ?? currentDate
            let dayExpenses = dataManager.expenses.filter {
                calendar.isDate($0.date, inSameDayAs: currentDate)
            }
            let dayTotal = dayExpenses.reduce(0) { $0 + $1.amount }

            if dayTotal <= dailyBudget {
                streak += 1
            } else {
                break
            }
        }

        return streak
    }

    private func calculateOverBudgetStreak() -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        var currentDate = today

        // Check today first
        let todayExpenses = dataManager.expenses.filter {
            calendar.isDate($0.date, inSameDayAs: currentDate)
        }
        let todayTotal = todayExpenses.reduce(0) { $0 + $1.amount }

        if todayTotal > dailyBudget {
            streak += 1
        } else {
            return 0
        }

        // Check previous days
        for _ in 1...6 { // Check up to 7 days total
            currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate) ?? currentDate
            let dayExpenses = dataManager.expenses.filter {
                calendar.isDate($0.date, inSameDayAs: currentDate)
            }
            let dayTotal = dayExpenses.reduce(0) { $0 + $1.amount }

            if dayTotal > dailyBudget {
                streak += 1
            } else {
                break
            }
        }

        return streak
    }

    private func nextOccurrenceString(for recurring: RecurringExpense) -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        guard let nextDate = recurring.nextOccurrenceAfter(date: today) else {
            return "No next occurrence"
        }

        let formatter = DateFormatter()

        if calendar.isDateInToday(nextDate) {
            return "Today"
        } else if calendar.isDateInTomorrow(nextDate) {
            return "Tomorrow"
        } else if let daysUntil = calendar.dateComponents([.day], from: today, to: nextDate).day, daysUntil <= 7 {
            formatter.dateFormat = "EEEE" // Day of week
            return formatter.string(from: nextDate)
        } else {
            formatter.dateStyle = .medium
            return formatter.string(from: nextDate)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // === BACK BUTTON HEADER WITH TITLE ===
            ZStack {
                // Centered title
                HStack {
                    Spacer()
                    Text("Today's Expenses")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)
                    Spacer()
                }

                // Back button on the left
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "arrow.left.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.colBackButtonIcon)
                    }

                    Spacer()
                }
            }
            .padding(.horizontal)
            .padding(.top, 5)
            .padding(.bottom, 5)

            ScrollView {
                VStack(spacing: 20) {
                    // === TOTAL SPENT CARD ===
                    VStack(spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Total Spent")
                                    .font(.subheadline)
                                    .foregroundColor(.colSecondaryText)

                                Text(todaySpent.formattedCurrency())
                                    .font(.system(size: 42, weight: .bold, design: .rounded))
                                    .foregroundColor(.colPrimaryText)
                            }

                            Spacer()

                            // Calendar icon for today
                            Button(action: {
                                showingCalendarView = true
                            }) {
                                ZStack {
                                    Circle()
                                        .fill(Color.colAccent.opacity(0.15))
                                        .frame(width: 64, height: 64)

                                    Image(systemName: "calendar")
                                        .font(.system(size: 28))
                                        .foregroundColor(.colAccent)
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                        }

                        // Quick stats row
                        HStack(spacing: 12) {
                            StatPill(
                                icon: yesterdayDifference >= 0 ? "arrow.up" : "arrow.down",
                                value: abs(yesterdayDifference).formattedCurrency(),
                                label: "vs yesterday",
                                color: yesterdayDifference >= 0 ? .red : .green
                            )

                            StatPill(
                                icon: "number",
                                value: "\(expenses.count)",
                                label: "transactions",
                                color: .colAccent
                            )
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.colCardBackground)
                            .shadow(color: themeManager.currentTheme == .midnight ? .white.opacity(0.05) : .black.opacity(0.06), radius: 12, x: 0, y: 4)
                    )
                    .padding(.horizontal)

                    // === UPCOMING EXPENSES ===
                    if !upcomingRecurringExpenses.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Upcoming")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.colPrimaryText)
                                .padding(.horizontal)

                            VStack(spacing: 12) {
                                ForEach(upcomingRecurringExpenses, id: \.id) { recurring in
                                    HStack(spacing: 12) {
                                        Image(systemName: recurring.effectiveCategory.icon)
                                            .font(.title3)
                                            .foregroundColor(recurring.effectiveCategory.color)
                                            .frame(width: 24, height: 24)

                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(recurring.note.isEmpty ? recurring.effectiveCategory.name : recurring.note)
                                                .font(.body)
                                                .fontWeight(.medium)
                                                .foregroundColor(.colPrimaryText)

                                            Text(nextOccurrenceString(for: recurring))
                                                .font(.caption)
                                                .foregroundColor(.colSecondaryText)
                                        }

                                        Spacer()

                                        Text(recurring.amount.formattedCurrency())
                                            .font(.headline)
                                            .fontWeight(.bold)
                                            .foregroundColor(.colPrimaryText)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.colCardBackground)
                                            .shadow(color: themeManager.currentTheme == .midnight ? .white.opacity(0.03) : .black.opacity(0.06), radius: 6, x: 0, y: 3)
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // === INDIVIDUAL TRANSACTIONS ===
                    if !expenses.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Transactions")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.colPrimaryText)
                                .padding(.horizontal)

                            VStack(spacing: 12) {
                                ForEach(expenses.sorted(by: { $0.date > $1.date }), id: \.id) { expense in
                                    HStack(spacing: 12) {
                                        Image(systemName: expense.effectiveCategory.icon)
                                            .font(.title3)
                                            .foregroundColor(expense.effectiveCategory.color)
                                            .frame(width: 24, height: 24)

                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(expense.note.isEmpty ? "No note" : expense.note)
                                                .font(.body)
                                                .fontWeight(.medium)
                                                .foregroundColor(.colPrimaryText)

                                            HStack {
                                                Text(expense.effectiveCategory.name)
                                                    .font(.caption)
                                                    .foregroundColor(.colSecondaryText)

                                                Text("•")
                                                    .font(.caption)
                                                    .foregroundColor(.colSecondaryText)

                                                Text(expense.date.formatted(date: .omitted, time: .shortened))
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
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.colCardBackground)
                                            .shadow(color: themeManager.currentTheme == .midnight ? .white.opacity(0.03) : .black.opacity(0.06), radius: 6, x: 0, y: 3)
                                    )
                                    .onTapGesture {
                                        selectedExpenseForDetail = expense
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                            showingTransactionDetail = true
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Bottom padding for safe scrolling
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 10)
            }
        }
        .background(Color.colBackground.ignoresSafeArea(.all))
        .onChange(of: showingTransactionDetail) { isShowing in
            if !isShowing {
                selectedExpenseForDetail = nil
            }
        }
        .fullScreenCover(isPresented: $showingTransactionDetail, onDismiss: {
            selectedExpenseForDetail = nil
        }) {
            if let expense = selectedExpenseForDetail {
                TransactionDetailView(
                    dataManager: dataManager,
                    expense: expense,
                    allExpenses: expenses,
                    isPresented: $showingTransactionDetail,
                    parentCategory: nil
                )
            }
        }
        .fullScreenCover(isPresented: $showingCalendarView) {
            CalendarView(dataManager: dataManager)
        }
    }
}
