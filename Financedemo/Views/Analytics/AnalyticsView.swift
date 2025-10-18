import SwiftUI

// MARK: - Analytics Screen - Category Breakdown & Insights
struct AnalyticsView: View {
    @ObservedObject var dataManager: BudgetDataManager
    @StateObject private var categoryManager = CategoryManager()
    @State private var showingSpendingGraph = false
    @State private var showingCompareView = false
    @State private var showingRecurringExpenses = false
    @State private var selectedCategory: CustomCategory?
    @State private var showElements = false
    @State private var selectedTransaction: Expense?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 32) {
                // === TOP SPACING ===
                Color.clear.frame(height: 70)

                // === STATS OVERVIEW ===
                if let totalSpent = totalSpentForTimeFrame() {
                    VStack(spacing: 24) {
                        // Total Spent - Large Display
                        VStack(spacing: 8) {
                            Text("Total Spent")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.colSecondaryText)
                                .textCase(.uppercase)
                                .tracking(1)

                            Text(totalSpent.formattedCurrency())
                                .font(.system(size: 48, weight: .bold))
                                .foregroundColor(.colPrimaryText)
                        }

                        // Secondary Stats Row
                        HStack(spacing: 40) {
                            VStack(spacing: 4) {
                                Text("\(transactionCountForTimeFrame())")
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundColor(.colPrimaryText)

                                Text("Transactions")
                                    .font(.caption)
                                    .foregroundColor(.colSecondaryText)
                            }

                            if transactionCountForTimeFrame() > 0 {
                                VStack(spacing: 4) {
                                    Text((totalSpent / Double(transactionCountForTimeFrame())).formattedCurrency())
                                        .font(.system(size: 24, weight: .semibold))
                                        .foregroundColor(.colPrimaryText)

                                    Text("Average")
                                        .font(.caption)
                                        .foregroundColor(.colSecondaryText)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // === DIVIDER ===
                Rectangle()
                    .fill(Color.colSecondaryText.opacity(0.1))
                    .frame(height: 1)
                    .padding(.horizontal, 24)

                // === QUICK INSIGHTS ===
                VStack(alignment: .leading, spacing: 16) {
                    Text("Quick Insights")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.colPrimaryText)
                        .padding(.horizontal, 24)

                    VStack(spacing: 12) {
                        // Row 1
                        HStack(spacing: 12) {
                            MinimalAnalyticsCard(
                                icon: "chart.pie.fill",
                                title: "Categories",
                                action: {
                                    if let firstCategory = categoryBreakdown().first {
                                        selectedCategory = firstCategory.category
                                    }
                                }
                            )

                            MinimalAnalyticsCard(
                                icon: "chart.xyaxis.line",
                                title: "Spending Trends",
                                action: { showingSpendingGraph = true }
                            )
                        }

                        // Row 2
                        HStack(spacing: 12) {
                            MinimalAnalyticsCard(
                                icon: "chart.bar.fill",
                                title: "Compare Periods",
                                action: { showingCompareView = true }
                            )

                            MinimalAnalyticsCard(
                                icon: "arrow.triangle.2.circlepath",
                                title: "Recurring",
                                action: { showingRecurringExpenses = true }
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // Bottom spacing
                Color.clear.frame(height: 80)
            }
        }
        .background(Color.colBackground.ignoresSafeArea())
        .onAppear {
            showElements = false
            withAnimation(.easeOut(duration: 0.3)) {
                showElements = true
            }
        }
        .fullScreenCover(isPresented: $showingSpendingGraph) {
            SpendingGraphView(dataManager: dataManager)
        }
        .fullScreenCover(isPresented: $showingCompareView) {
            CompareView(dataManager: dataManager)
        }
        .fullScreenCover(isPresented: $showingRecurringExpenses) {
            RecurringExpensesManagementView(dataManager: dataManager)
        }
        .fullScreenCover(item: $selectedCategory) { category in
            CategoryDetailView(
                dataManager: dataManager,
                category: category,
                isPresented: Binding(
                    get: { selectedCategory != nil },
                    set: { if !$0 { selectedCategory = nil } }
                )
            )
        }
        .sheet(item: $selectedTransaction) { transaction in
            TransactionDetailView(
                dataManager: dataManager,
                expense: transaction,
                allExpenses: nil,
                isPresented: Binding(
                    get: { selectedTransaction != nil },
                    set: { if !$0 { selectedTransaction = nil } }
                ),
                parentCategory: nil
            )
        }
    }

    // MARK: - Helper Functions

    private func totalSpentForTimeFrame() -> Double? {
        let expenses = expensesForTimeFrame()
        guard !expenses.isEmpty else { return nil }
        return expenses.reduce(0) { $0 + $1.amount }
    }

    private func transactionCountForTimeFrame() -> Int {
        return expensesForTimeFrame().count
    }

    private func expensesForTimeFrame() -> [Expense] {
        return dataManager.expenses
    }

    private func categoryBreakdown() -> [(category: CustomCategory, amount: Double, percentage: Double, transactionCount: Int)] {
        let expenses = expensesForTimeFrame()
        guard !expenses.isEmpty else { return [] }

        let totalSpent = expenses.reduce(0) { $0 + $1.amount }

        // Group by category
        var categoryTotals: [UUID: (category: CustomCategory, amount: Double, count: Int)] = [:]

        for expense in expenses {
            if let categoryId = expense.categoryId,
               let category = categoryManager.allCategories.first(where: { $0.id == categoryId }) {
                if var existing = categoryTotals[categoryId] {
                    existing.amount += expense.amount
                    existing.count += 1
                    categoryTotals[categoryId] = existing
                } else {
                    categoryTotals[categoryId] = (category: category, amount: expense.amount, count: 1)
                }
            }
        }

        // Convert to array and calculate percentages
        return categoryTotals.values.map { item in
            (
                category: item.category,
                amount: item.amount,
                percentage: (item.amount / totalSpent) * 100,
                transactionCount: item.count
            )
        }.sorted { $0.amount > $1.amount } // Sort by highest spending
    }
}

// MARK: - Minimal Analytics Card
struct MinimalAnalyticsCard: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 24, weight: .regular))
                        .foregroundColor(.colAccent.opacity(0.7))
                }
                .padding(.top, 16)
                .padding(.trailing, 16)

                Spacer()

                HStack {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.colPrimaryText)
                        .lineLimit(1)
                    Spacer()
                }
                .padding(.leading, 16)
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.colCardBackground)
                    .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Old Category Breakdown Row (kept for compatibility)
struct CategoryBreakdownRow: View {
    let category: CustomCategory
    let amount: Double
    let percentage: Double
    let transactionCount: Int
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                HStack(spacing: 15) {
                    // Category icon
                    Image(systemName: category.icon)
                        .font(.title2)
                        .foregroundColor(category.color)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(category.color.opacity(0.15))
                        )

                    // Category info
                    VStack(alignment: .leading, spacing: 4) {
                        Text(category.name)
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.colPrimaryText)

                        Text("\(transactionCount) transaction\(transactionCount == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundColor(.colSecondaryText)
                    }

                    Spacer()

                    // Amount and percentage
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(amount.formattedCurrency())
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.colPrimaryText)

                        Text(String(format: "%.1f%%", percentage))
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(category.color)
                    }

                    // Chevron
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.colSecondaryText.opacity(0.5))
                }

                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.colSecondaryText.opacity(0.1))
                            .frame(height: 6)

                        // Filled portion
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [category.color, category.color.opacity(0.7)]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * CGFloat(percentage / 100), height: 6)
                    }
                }
                .frame(height: 6)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.colInputBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(category.color.opacity(0.2), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Quick Action Button
struct QuickActionButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 15) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.colAccent)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(Color.colAccent.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.colSecondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.colSecondaryText.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.colInputBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.colAccent.opacity(0.2), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Category Detail View
struct CategoryDetailView: View {
    @ObservedObject var dataManager: BudgetDataManager
    let category: CustomCategory
    @Binding var isPresented: Bool
    @State private var showElements = false
    @State private var selectedTransaction: Expense?
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        NavigationView {
            ZStack {
                Color.colBackground.ignoresSafeArea(.all)

                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        VStack(spacing: 20) {
                            Image(systemName: category.icon)
                                .font(.system(size: 50))
                                .foregroundColor(category.color)
                                .opacity(showElements ? 1.0 : 0.0)
                                .scaleEffect(showElements ? 1.0 : 0.8)
                                .animation(.easeOut(duration: 0.4), value: showElements)

                            Text(category.name)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.colPrimaryText)

                            Text("All Time")
                                .font(.subheadline)
                                .foregroundColor(.colSecondaryText)
                        }
                        .padding(.top, 20)

                        // Summary
                        VStack(spacing: 15) {
                            HStack {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Total Spent")
                                        .font(.subheadline)
                                        .foregroundColor(.colSecondaryText)

                                    Text(categoryTotal().formattedCurrency())
                                        .font(.system(size: 28, weight: .bold, design: .rounded))
                                        .foregroundColor(.colPrimaryText)
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 8) {
                                    Text("Transactions")
                                        .font(.subheadline)
                                        .foregroundColor(.colSecondaryText)

                                    Text("\(categoryExpenses().count)")
                                        .font(.system(size: 28, weight: .bold, design: .rounded))
                                        .foregroundColor(category.color)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 20)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(category.color.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(category.color.opacity(0.3), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                        )
                        .padding(.horizontal)

                        // Subcategory breakdown
                        if !subcategoryBreakdown().isEmpty {
                            VStack(alignment: .leading, spacing: 15) {
                                Text("Subcategory Breakdown")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.colPrimaryText)
                                    .padding(.horizontal, 20)
                                    .padding(.top, 18)

                                VStack(spacing: 12) {
                                    ForEach(subcategoryBreakdown(), id: \.name) { item in
                                        SubcategoryBreakdownRow(
                                            name: item.name.isEmpty ? "No subcategory" : item.name,
                                            amount: item.amount,
                                            count: item.count,
                                            categoryColor: category.color
                                        )
                                    }
                                }
                                .padding(.horizontal, 20)
                                .padding(.bottom, 18)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.colCardBackground)
                                    .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                            )
                            .padding(.horizontal)
                        }

                        // Recent transactions
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Recent Transactions")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.colPrimaryText)
                                .padding(.horizontal, 20)
                                .padding(.top, 18)

                            VStack(spacing: 12) {
                                ForEach(categoryExpenses().prefix(10)) { expense in
                                    TransactionRow(
                                        expense: expense,
                                        categoryColor: category.color,
                                        onTap: {
                                            selectedTransaction = expense
                                        }
                                    )
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 18)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.colCardBackground)
                                .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                        )
                        .padding(.horizontal)

                        Color.clear.frame(height: 50)
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Color.colBackground, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: { presentationMode.wrappedValue.dismiss() }) {
                            Image(systemName: "arrow.left.circle.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.colAccent)
                        }
                    }

                    ToolbarItem(placement: .principal) {
                        Text("Category Details")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.colPrimaryText)
                    }
                }
            }
        }
        .onAppear {
            showElements = false
            withAnimation {
                showElements = true
            }
        }
        .sheet(item: $selectedTransaction) { transaction in
            TransactionDetailView(
                dataManager: dataManager,
                expense: transaction,
                allExpenses: nil,
                isPresented: Binding(
                    get: { selectedTransaction != nil },
                    set: { if !$0 { selectedTransaction = nil } }
                ),
                parentCategory: nil
            )
        }
    }

    private func categoryExpenses() -> [Expense] {
        return dataManager.expenses.filter { $0.categoryId == category.id }.sorted { $0.date > $1.date }
    }

    private func categoryTotal() -> Double {
        return categoryExpenses().reduce(0) { $0 + $1.amount }
    }

    private func subcategoryBreakdown() -> [(name: String, amount: Double, count: Int)] {
        let expenses = categoryExpenses()
        var subcategoryTotals: [String: (amount: Double, count: Int)] = [:]

        for expense in expenses {
            let subcategoryName = expense.note ?? ""
            if var existing = subcategoryTotals[subcategoryName] {
                existing.amount += expense.amount
                existing.count += 1
                subcategoryTotals[subcategoryName] = existing
            } else {
                subcategoryTotals[subcategoryName] = (amount: expense.amount, count: 1)
            }
        }

        return subcategoryTotals.map { (name: $0.key, amount: $0.value.amount, count: $0.value.count) }
            .sorted { $0.amount > $1.amount }
    }
}

// MARK: - Subcategory Breakdown Row
struct SubcategoryBreakdownRow: View {
    let name: String
    let amount: Double
    let count: Int
    let categoryColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "tag.fill")
                .font(.callout)
                .foregroundColor(categoryColor)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.colPrimaryText)

                Text("\(count) transaction\(count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundColor(.colSecondaryText)
            }

            Spacer()

            Text(amount.formattedCurrency())
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.colPrimaryText)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.colInputBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(categoryColor.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

// MARK: - Transaction Row
struct TransactionRow: View {
    let expense: Expense
    let categoryColor: Color
    var onTap: (() -> Void)? = nil

    var body: some View {
        Button(action: {
            onTap?()
        }) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(expense.note.isEmpty ? "No subcategory" : expense.note)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.colPrimaryText)

                    Text(expense.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundColor(.colSecondaryText)
                }

                Spacer()

                HStack(spacing: 8) {
                    Text(expense.amount.formattedCurrency())
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.colPrimaryText)

                    if onTap != nil {
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.colSecondaryText.opacity(0.5))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.colInputBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(categoryColor.opacity(0.2), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Preview
#if DEBUG
struct AnalyticsView_Previews: PreviewProvider {
    static var previews: some View {
        let dataManager = BudgetDataManager()
        return AnalyticsView(dataManager: dataManager)
            .previewDisplayName("Analytics Screen")
    }
}
#endif
