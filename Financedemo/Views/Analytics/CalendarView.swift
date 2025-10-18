import SwiftUI

// MARK: - Calendar View
struct CalendarView: View {
    @ObservedObject var dataManager: BudgetDataManager
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    @State private var currentMonth = Date()
    @State private var selectedDay: Int? = nil
    @State private var selectedExpenseForDetail: (expense: Expense, categoryExpenses: [Expense])? = nil

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Calendar Card
                    VStack(spacing: 20) {
                    // Calendar title and hamburger menu
                    HStack {
                        Text("Calendar")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.colPrimaryText)

                        Spacer()

                        Button(action: {
                            // Hamburger menu action
                        }) {
                            Image(systemName: "line.3.horizontal")
                                .font(.system(size: 20))
                                .foregroundColor(.colPrimaryText)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                    // Month selector with navigation arrows
                    HStack {
                        // Left arrow
                        Button(action: {
                            changeMonth(by: -1)
                        }) {
                            ZStack {
                                Circle()
                                    .fill(themeManager.currentTheme == .midnight ? Color.colCardBackground : Color(red: 0.98, green: 0.98, blue: 0.98))
                                    .frame(width: 36, height: 36)
                                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)

                                Image(systemName: "arrow.left")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.colPrimaryText)
                            }
                        }
                        .buttonStyle(PlainButtonStyle())

                        Spacer()

                        // Month display
                        Text(monthYearString)
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.colPrimaryText)

                        Spacer()

                        // Right arrow
                        Button(action: {
                            changeMonth(by: 1)
                        }) {
                            ZStack {
                                Circle()
                                    .fill(themeManager.currentTheme == .midnight ? Color.colCardBackground : Color(red: 0.98, green: 0.98, blue: 0.98))
                                    .frame(width: 36, height: 36)
                                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)

                                Image(systemName: "arrow.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.colPrimaryText)
                            }
                        }
                        .buttonStyle(PlainButtonStyle())
                        .opacity(isFutureMonth ? 0.4 : 1.0)
                    }
                    .padding(.horizontal, 20)

                    // Calendar grid
                    VStack(spacing: 0) {
                        // Weekday headers
                        HStack(spacing: 0) {
                            ForEach(weekdaySymbols, id: \.self) { day in
                                Text(day)
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.colSecondaryText)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.bottom, 8)

                        // Calendar days grid
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 1) {
                            ForEach(Array(daysInMonth.enumerated()), id: \.offset) { index, day in
                                if day == 0 {
                                    // Empty cell for days before month starts
                                    Color.clear
                                        .aspectRatio(1, contentMode: .fit)
                                } else {
                                    // Day cell
                                    GeometryReader { geo in
                                        let isSelected = selectedDay == day

                                        Text("\(day)")
                                            .font(.system(size: min(geo.size.width * 0.35, 14), weight: .medium))
                                            .foregroundColor(textColorForDay(day))
                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                            .background(
                                                RoundedRectangle(cornerRadius: min(geo.size.width * 0.2, 8))
                                                    .fill(backgroundColorForDay(day))
                                            )
                                            .scaleEffect(isSelected ? 1.05 : 1.0)
                                            .opacity(isFutureDay(day) ? 0.3 : 1.0)
                                            .zIndex(isSelected ? 1 : 0)
                                            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isSelected)
                                            .onTapGesture {
                                                // Haptic feedback
                                                let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                                impactFeedback.impactOccurred()

                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                                    // Toggle: deselect if already selected, otherwise select
                                                    if selectedDay == day {
                                                        selectedDay = nil
                                                    } else {
                                                        selectedDay = day
                                                    }
                                                }
                                            }
                                    }
                                    .aspectRatio(1, contentMode: .fit)
                                }
                            }
                        }
                        .padding(.horizontal, 6)
                    }
                    .padding(.vertical, 20)
                    .id(currentMonth)
                    .transition(.opacity)
                }
                .padding(.bottom, 20)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(themeManager.currentTheme == .midnight ? Color.colCardBackground : Color(red: 0.96, green: 0.96, blue: 0.96))
                        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
                )
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .contentShape(Rectangle())
                .onTapGesture {
                    // Dismiss popup when tapping calendar background
                    if selectedDay != nil {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            selectedDay = nil
                        }
                    }
                }
                .highPriorityGesture(
                    DragGesture(minimumDistance: 20)
                        .onEnded { value in
                            let horizontalDistance = value.translation.width
                            let verticalDistance = value.translation.height

                            // Only respond to primarily horizontal swipes (at least 3x more horizontal than vertical)
                            if abs(horizontalDistance) > 60 && abs(horizontalDistance) > abs(verticalDistance) * 3 {
                                if horizontalDistance > 0 {
                                    // Swipe right - go to previous month
                                    changeMonth(by: -1)
                                } else {
                                    // Swipe left - go to next month
                                    changeMonth(by: 1)
                                }
                            }
                        }
                )

                // Day Details Popup
                if let day = selectedDay {
                    let dayDate = getDateForDay(day)
                    let dayExpenses = dataManager.expenses.filter { expense in
                        Calendar.current.isDate(expense.date, inSameDayAs: dayDate)
                    }.sorted(by: { $0.date > $1.date })
                    let dayTotal = dayExpenses.reduce(0) { $0 + $1.amount }

                    DayDetailsInfoCard(
                        periodLabel: formatDate(dayDate),
                        amount: dayTotal,
                        expenses: dayExpenses,
                        monthAverage: monthAverageForCurrentMonth(),
                        dailyBudget: dailyBudgetForMonth(),
                        averageLabel: "monthly average",
                        selectedExpenseForDetail: $selectedExpenseForDetail,
                        onDismiss: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                self.selectedDay = nil
                            }
                        }
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 30)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.9).combined(with: .opacity),
                        removal: .scale(scale: 0.9).combined(with: .opacity)
                    ))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selectedDay)
                }

                    // Bottom padding for safe scrolling
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 20)
            }
            .background(Color.colBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.colBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "arrow.left.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.colAccent)
                    }
                }

                // NOTE: Always use ToolbarItem(placement: .principal) with .foregroundColor(.colPrimaryText)
                // for navigation titles instead of .navigationTitle() + .toolbarColorScheme(.dark)
                ToolbarItem(placement: .principal) {
                    Text("Schedule")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)
                }
            }
        }
        .fullScreenCover(item: Binding(
            get: { selectedExpenseForDetail?.expense },
            set: { if $0 == nil { selectedExpenseForDetail = nil } }
        )) { expense in
            let categoryExpenses = selectedExpenseForDetail?.categoryExpenses ?? []
            let _ = print("DEBUG: fullScreenCover triggered with allExpenses count: \(categoryExpenses.count)")
            TransactionDetailView(
                dataManager: dataManager,
                expense: expense,
                allExpenses: categoryExpenses,
                isPresented: Binding(
                    get: { selectedExpenseForDetail != nil },
                    set: { if !$0 { selectedExpenseForDetail = nil } }
                ),
                parentCategory: nil
            )
        }
    }

    // MARK: - Helper Properties
    private var monthYearString: String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        let now = Date()

        let currentComponents = calendar.dateComponents([.year, .month], from: currentMonth)
        let nowComponents = calendar.dateComponents([.year, .month], from: now)

        guard let currentYear = currentComponents.year,
              let currentMonthNum = currentComponents.month,
              let nowYear = nowComponents.year,
              let nowMonthNum = nowComponents.month else {
            formatter.dateFormat = "MMMM"
            return formatter.string(from: currentMonth)
        }

        // Calculate if viewing is more than a year in past or any time in future past new year
        let isPastYear = (nowYear - currentYear > 1) ||
                        (nowYear - currentYear == 1 && nowMonthNum > currentMonthNum)
        let isFutureYear = currentYear > nowYear

        if isPastYear || isFutureYear {
            // More than a year ago OR future year - show month and year
            formatter.dateFormat = "MMMM yyyy"
        } else {
            // Within the last year - show month only
            formatter.dateFormat = "MMMM"
        }

        return formatter.string(from: currentMonth)
    }

    private var isCurrentMonth: Bool {
        let calendar = Calendar.current
        let now = Date()
        let currentComponents = calendar.dateComponents([.year, .month], from: currentMonth)
        let nowComponents = calendar.dateComponents([.year, .month], from: now)

        return currentComponents.year == nowComponents.year &&
               currentComponents.month == nowComponents.month
    }

    private var isFutureMonth: Bool {
        let calendar = Calendar.current
        let now = Date()
        let currentComponents = calendar.dateComponents([.year, .month], from: currentMonth)
        let nowComponents = calendar.dateComponents([.year, .month], from: now)

        guard let currentYear = currentComponents.year,
              let currentMonthNum = currentComponents.month,
              let nowYear = nowComponents.year,
              let nowMonthNum = nowComponents.month else {
            return false
        }

        // Check if viewing month is in the future
        return currentYear > nowYear || (currentYear == nowYear && currentMonthNum >= nowMonthNum)
    }

    private var weekdaySymbols: [String] {
        let formatter = DateFormatter()
        return formatter.veryShortWeekdaySymbols
    }

    private var daysInMonth: [Int] {
        let calendar = Calendar.current

        // Get the first day of the month
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        guard let firstDayOfMonth = calendar.date(from: components) else { return [] }

        // Get the number of days in the month
        guard let range = calendar.range(of: .day, in: .month, for: firstDayOfMonth) else { return [] }
        let numberOfDays = range.count

        // Get the weekday of the first day (1 = Sunday, 7 = Saturday)
        let firstWeekday = calendar.component(.weekday, from: firstDayOfMonth)

        // Create array with empty slots (0) before the first day
        var days: [Int] = Array(repeating: 0, count: firstWeekday - 1)

        // Add the actual days of the month
        days += Array(1...numberOfDays)

        return days
    }

    // MARK: - Helper Functions
    private func changeMonth(by value: Int) {
        let calendar = Calendar.current
        let now = Date()

        // Calculate the new month
        guard let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) else { return }

        // Check if new month is more than 1 year in the future or past
        if let oneYearFromNow = calendar.date(byAdding: .year, value: 1, to: now),
           let oneYearAgo = calendar.date(byAdding: .year, value: -1, to: now) {
            let newMonthComponents = calendar.dateComponents([.year, .month], from: newMonth)
            let futureComponents = calendar.dateComponents([.year, .month], from: oneYearFromNow)
            let pastComponents = calendar.dateComponents([.year, .month], from: oneYearAgo)

            if let newYear = newMonthComponents.year,
               let newMonthNum = newMonthComponents.month,
               let maxYear = futureComponents.year,
               let maxMonth = futureComponents.month,
               let minYear = pastComponents.year,
               let minMonth = pastComponents.month {
                // Don't allow going beyond 1 year in the future
                if newYear > maxYear || (newYear == maxYear && newMonthNum > maxMonth) {
                    return
                }
                // Don't allow going beyond 1 year in the past
                if newYear < minYear || (newYear == minYear && newMonthNum < minMonth) {
                    return
                }
            }
        }

        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()

        withAnimation(.easeInOut(duration: 0.3)) {
            // Dismiss popup when changing months
            selectedDay = nil
            currentMonth = newMonth
        }
    }

    private func getDateForDay(_ day: Int) -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        var dateComponents = DateComponents()
        dateComponents.year = components.year
        dateComponents.month = components.month
        dateComponents.day = day
        return calendar.date(from: dateComponents) ?? Date()
    }

    private func spendingForDay(_ day: Int) -> Double {
        let date = getDateForDay(day)
        let calendar = Calendar.current

        // Filter expenses for this specific day
        let dayExpenses = dataManager.expenses.filter { expense in
            calendar.isDate(expense.date, inSameDayAs: date)
        }

        return dayExpenses.reduce(0) { $0 + $1.amount }
    }

    private func dailyBudgetForMonth() -> Double {
        guard let budget = dataManager.budget else { return 0 }

        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        guard let firstDayOfMonth = calendar.date(from: components) else { return 0 }
        guard let range = calendar.range(of: .day, in: .month, for: firstDayOfMonth) else { return 0 }
        let daysInMonth = range.count

        // Calculate daily budget based on the budget period
        switch budget.period {
        case .daily:
            return budget.amount
        case .weekly:
            return budget.amount / 7.0
        case .monthly:
            return budget.amount / Double(daysInMonth)
        case .yearly:
            return budget.amount / 365.0
        }
    }

    private func monthAverageForCurrentMonth() -> Double {
        let calendar = Calendar.current
        let monthExpenses = dataManager.expenses.filter { expense in
            let expenseComponents = calendar.dateComponents([.year, .month], from: expense.date)
            let currentComponents = calendar.dateComponents([.year, .month], from: currentMonth)
            return expenseComponents.year == currentComponents.year &&
                   expenseComponents.month == currentComponents.month
        }

        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        guard let firstDayOfMonth = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .month, for: firstDayOfMonth) else {
            return 0
        }
        let daysInMonth = range.count
        let monthTotal = monthExpenses.reduce(0) { $0 + $1.amount }
        return monthTotal / Double(daysInMonth)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    private func backgroundColorForDay(_ day: Int) -> Color {
        let spending = spendingForDay(day)
        let dailyBudget = dailyBudgetForMonth()

        if spending == 0 {
            // No spending - white/light gray
            return themeManager.currentTheme == .midnight ? Color.gray.opacity(0.2) : Color.white
        } else if spending > dailyBudget {
            // Over budget - red
            return Color.red.opacity(0.7)
        } else {
            // Under budget - green
            return Color.green.opacity(0.7)
        }
    }

    private func textColorForDay(_ day: Int) -> Color {
        let spending = spendingForDay(day)

        if spending == 0 {
            // No spending - normal text color
            return .colPrimaryText
        } else {
            // Has spending - white text for better contrast on colored backgrounds
            return .white
        }
    }

    private func isFutureDay(_ day: Int) -> Bool {
        let calendar = Calendar.current
        let now = Date()
        let today = calendar.startOfDay(for: now)

        // Get the actual date for this day
        let dayDate = getDateForDay(day)
        let dayStart = calendar.startOfDay(for: dayDate)

        // Simply compare: is this day after today?
        return dayStart > today
    }
}

// MARK: - Reusable Day/Period Details Info Component
struct DayDetailsInfoCard: View {
    let periodLabel: String
    let amount: Double
    let expenses: [Expense]
    let monthAverage: Double
    let dailyBudget: Double
    let averageLabel: String
    @Binding var selectedExpenseForDetail: (expense: Expense, categoryExpenses: [Expense])?
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Selected Period")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.colSecondaryText)

                    Text(periodLabel)
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)
                }

                Spacer()

                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        onDismiss()
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.colSecondaryText)
                }
            }

            Divider()
                .background(Color.colSecondaryText.opacity(0.3))

            // Amount and Comparison
            VStack(spacing: 12) {
                // Main Amount
                VStack(spacing: 4) {
                    Text("Amount Spent")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.colSecondaryText)

                    Text(amount.formattedCurrency())
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(amount > 0 ? .colAccent : .colSecondaryText)
                }

                // Comparison with average
                let percentageDiff = monthAverage > 0 ? ((amount - monthAverage) / monthAverage) * 100 : 0

                HStack(spacing: 8) {
                    Image(systemName: percentageDiff >= 0 ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                        .foregroundColor(percentageDiff >= 0 ? .red : .green)
                        .font(.caption)

                    Text("\(String(format: "%.0f", abs(percentageDiff)))% \(percentageDiff >= 0 ? "above" : "below") \(averageLabel)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.colSecondaryText)

                    Text("(\(monthAverage.formattedCurrency())/day)")
                        .font(.caption2)
                        .foregroundColor(.colSecondaryText.opacity(0.8))
                }

                // Budget goal comparison
                if dailyBudget > 0 {
                    let budgetPercentageDiff = dailyBudget > 0 ? ((amount - dailyBudget) / dailyBudget) * 100 : 0

                    HStack(spacing: 8) {
                        let isOnPar = abs(budgetPercentageDiff) <= 5

                        if isOnPar {
                            Image(systemName: "target")
                                .foregroundColor(.colAccent)
                                .font(.caption)
                        } else {
                            Image(systemName: budgetPercentageDiff >= 0 ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                                .foregroundColor(budgetPercentageDiff >= 0 ? .orange : .green)
                                .font(.caption)
                        }

                        if isOnPar {
                            Text("On par with budget goal")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.colSecondaryText)
                        } else {
                            Text("\(String(format: "%.0f", abs(budgetPercentageDiff)))% \(budgetPercentageDiff >= 0 ? "above" : "under") budget goal")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.colSecondaryText)
                        }

                        Text("(\(dailyBudget.formattedCurrency())/day)")
                            .font(.caption2)
                            .foregroundColor(.colSecondaryText.opacity(0.8))
                    }
                }
            }

            // Transaction Details Section
            if !expenses.isEmpty {
                Divider()
                    .background(Color.colSecondaryText.opacity(0.3))

                VStack(alignment: .leading, spacing: 12) {
                    // Section Header
                    HStack {
                        Text("Transactions")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.colPrimaryText)

                        Spacer()

                        Text("\(expenses.count) transaction\(expenses.count == 1 ? "" : "s")")
                            .font(.caption2)
                            .foregroundColor(.colSecondaryText)
                    }

                    // Spending by Category
                    let categoryGroups = Dictionary(grouping: expenses) { $0.effectiveCategory }
                        .sorted { $0.value.reduce(0) { $0 + $1.amount } > $1.value.reduce(0) { $0 + $1.amount } }

                    VStack(spacing: 12) {
                        ForEach(Array(categoryGroups.enumerated()), id: \.offset) { categoryIndex, categoryGroup in
                            let category = categoryGroup.key
                            let categoryExpenses = categoryGroup.value.sorted { $0.date > $1.date }
                            let categoryAmount = categoryExpenses.reduce(0) { $0 + $1.amount }
                            let percentage = amount > 0 ? (categoryAmount / amount) * 100 : 0

                            VStack(alignment: .leading, spacing: 8) {
                                // Category header
                                HStack(spacing: 12) {
                                    Image(systemName: category.icon)
                                        .font(.caption)
                                        .foregroundColor(category.color)
                                        .frame(width: 16)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(category.name)
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.colPrimaryText)

                                        Text("\(String(format: "%.0f", percentage))% of spending")
                                            .font(.caption2)
                                            .foregroundColor(.colSecondaryText.opacity(0.8))
                                    }

                                    Spacer()

                                    Text(categoryAmount.formattedCurrency())
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.colPrimaryText)
                                }

                                // Individual expenses under this category
                                VStack(spacing: 6) {
                                    ForEach(categoryExpenses, id: \.id) { expense in
                                        ExpenseDetailRow(expense: expense, categoryColor: category.color)
                                            .onTapGesture {
                                                print("DEBUG: Setting expense with \(categoryExpenses.count) category expenses")
                                                selectedExpenseForDetail = (expense: expense, categoryExpenses: categoryExpenses)
                                            }
                                    }
                                }
                            }

                            // Show divider between all categories except the last one
                            if categoryIndex < categoryGroups.count - 1 {
                                Divider()
                                    .background(Color.colSecondaryText.opacity(0.1))
                                    .padding(.top, 4)
                            }
                        }
                    }
                }
            } else {
                Divider()
                    .background(Color.colSecondaryText.opacity(0.3))

                HStack {
                    Image(systemName: "creditcard.circle")
                        .font(.title2)
                        .foregroundColor(.colSecondaryText.opacity(0.5))

                    Text("No transactions recorded")
                        .font(.caption)
                        .foregroundColor(.colSecondaryText)
                        .italic()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.colCardBackground)
                .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 3)
        )
    }
}

// MARK: - Expense Detail Row
struct ExpenseDetailRow: View {
    let expense: Expense
    let categoryColor: Color

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(categoryColor.opacity(0.3))
                .frame(width: 4, height: 4)
                .padding(.leading, 28)

            Text(expense.note.isEmpty ? "No note" : expense.note)
                .font(.caption2)
                .foregroundColor(.colSecondaryText)
                .lineLimit(1)

            if expense.recurringExpenseId != nil {
                Image(systemName: "repeat.circle.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.colSecondaryText.opacity(0.6))
            }

            Spacer()

            Text(expense.amount.formattedCurrency())
                .font(.caption2)
                .foregroundColor(.colSecondaryText)
        }
    }
}
