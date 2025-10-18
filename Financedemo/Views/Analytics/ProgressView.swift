import SwiftUI

// MARK: - Progress Screen - BUDGET OVERVIEW AND STATISTICS
struct ProgressView: View {
    @ObservedObject var dataManager: BudgetDataManager
    @EnvironmentObject var themeManager: ThemeManager
    let isActiveTab: Bool
    @Binding var selectedTab: Int
    @State private var showElements = false        // Controls entrance animations
    @State private var showingCategoryDetail = false
    @State private var selectedCategoryForDetail: CustomCategory? = nil
    @State private var selectedExpenseForDetail: Expense? = nil
    @State private var selectedCategoryForAnalytics: CustomCategory? = nil
    @State private var showingBudgetEdit = false
    @State private var showingSpendingView = false
    @State private var showingAllExpenses = false
    @State private var showingSpendingGraph = false
    @State private var showingRecurringExpenses = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 30) {
                if let budget = dataManager.budget {
                    // === TOP SPACING ===
                    Color.clear.frame(height: 80) // Space for fixed logo

                // === TODAY VIEW ===
                TodayView(dataManager: dataManager, selectedTab: $selectedTab)
                    .opacity(showElements ? 1.0 : 0.0)
                    .offset(y: showElements ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.15), value: showElements)
                
                // === BUDGET OVERVIEW CARD ===
                BudgetOverviewCard(dataManager: dataManager, showElements: showElements)
                .padding(.horizontal, 8)
               // .padding(.top, )
                .padding(.bottom, 17)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.colCardBackground)
                )
                .opacity(showElements ? 1.0 : 0.0)
                .animation(.easeOut(duration: 0.5).delay(0.2), value: showElements)
                .onTapGesture {
                    selectedCategoryForDetail = nil  // No specific category selected
                    showingCategoryDetail = true
                }
                    
                // === STATS CARDS SECTION WITH EXPLOSIVE ENTRANCE ===
                // Edit colors: colStatBudget, colStatSpent, colStatRemaining
                /* Remove these 3 for now
                 
                 VStack(spacing: 15) {
                    // Top row: Budget and Spent cards
                    HStack(spacing: 15) {
                        Button(action: {
                            showingBudgetEdit = true
                        }) {
                            StatCard(
                                title: "Budget",
                                value: budget.amount.formattedCurrency(),
                                color: .colStatBudget // Edit with colStatBudget
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                        .opacity(showElements ? 1.0 : 0.0)
                        .offset(y: showElements ? 0 : 20)
                        .animation(.easeOut(duration: 0.5).delay(0.1), value: showElements)
                        
                        Button(action: {
                            showingSpendingView = true
                        }) {
                            StatCard(
                                title: "Spent",
                                value: dataManager.totalSpent.formattedCurrency(),
                                color: .colStatSpent // Edit with colStatSpent
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                        .opacity(showElements ? 1.0 : 0.0)
                        .offset(y: showElements ? 0 : 20)
                        .animation(.easeOut(duration: 0.5).delay(0.2), value: showElements)
                    }
                    
                    // Bottom row: Remaining card (full width)
                    StatCard(
                        title: "Remaining",
                        value: dataManager.remainingAmount.formattedCurrency(),
                        color: .colStatRemaining // Edit with colStatRemaining
                    )
                    .opacity(showElements ? 1.0 : 0.0)
                    .offset(y: showElements ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.3), value: showElements)
                }
                    */
                // === RECENT EXPENSES LIST (shows last 3 expenses) ===
                if !dataManager.expenses.isEmpty {
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Text("Recent Expenses")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.colPrimaryText)
                            
                            Spacer()
                            
                            // Modern See All button
                            Button(action: {
                                showingAllExpenses = true
                            }) {
                                HStack(spacing: 6) {
                                    Text("See All")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 16))
                                }
                                .foregroundColor(.colOnAccent)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [.colGradient2, .colGradient1]),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(20)
                                .shadow(color: .colAccent.opacity(0.3), radius: 4, x: 0, y: 2)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        
                        // Group expenses by category for consistent styling (exclude future expenses)
                        let now = Date()
                        let nonFutureExpenses = dataManager.expenses.filter { $0.date <= now }
                        let recentExpenses = Array(nonFutureExpenses.sorted(by: { $0.date > $1.date }).prefix(3))
                        let groupedExpenses = Dictionary(grouping: recentExpenses) { expense in
                            expense.effectiveCategory
                        }
                        
                        // Sort categories by most recent expense date, then by total amount if dates are equal
                        let sortedCategories = Array(groupedExpenses.keys).sorted { category1, category2 in
                            let mostRecentDate1 = groupedExpenses[category1]?.max(by: { $0.date < $1.date })?.date ?? Date.distantPast
                            let mostRecentDate2 = groupedExpenses[category2]?.max(by: { $0.date < $1.date })?.date ?? Date.distantPast

                            // If dates are equal (same time), sort by category total spending
                            if mostRecentDate1 == mostRecentDate2 {
                                let total1 = groupedExpenses[category1]?.reduce(0) { $0 + $1.amount } ?? 0
                                let total2 = groupedExpenses[category2]?.reduce(0) { $0 + $1.amount } ?? 0
                                return total1 > total2
                            }

                            return mostRecentDate1 > mostRecentDate2
                        }
                        
                        ForEach(sortedCategories, id: \.self) { category in
                            let categoryExpenses = groupedExpenses[category] ?? []
                            let categoryTotal = categoryExpenses.reduce(0) { sum, expense in 
                                sum + expense.amount 
                            }
                            
                            VStack(alignment: .leading, spacing: 10) {
                                // Category header with total
                                HStack(spacing: 12) {
                                    Image(systemName: category.icon)
                                        .font(.title3)
                                        .foregroundColor(category.color)
                                        .frame(width: 24, height: 24)
                                    
                                    Text(category.name)
                                        .font(.headline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.colPrimaryText)
                                    
                                    Spacer()
                                    
                                    Text(categoryTotal.formattedCurrency())
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(category.color)
                                }
                                
                                // Individual expenses in this category
                                ForEach(categoryExpenses.sorted(by: { $0.date > $1.date }), id: \.id) { expense in
                                    RecentExpenseCard(expense: expense, category: category)
                                        .onTapGesture {
                                            selectedExpenseForDetail = expense
                                        }
                                }
                            }
                            .padding()
                            .background(Color.colCardBackground)
                            .cornerRadius(20)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.colCardBackground.opacity(0.7), lineWidth: 1)
                            )
                            .onTapGesture {
                                selectedCategoryForAnalytics = category
                            }
                        }
                    }
                    .padding(.top)
                    .opacity(showElements ? 1.0 : 0.0)
                    .offset(y: showElements ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.25), value: showElements)

                    // View Recurring Expenses Button
                    Button(action: {
                        showingRecurringExpenses = true
                    }) {
                        HStack {
                            Image(systemName: "repeat.circle.fill")
                                .font(.system(size: 20))
                            Text("View Recurring Expenses")
                                .font(.headline)
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.colOnAccent)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                gradient: Gradient(colors: [.colGradient2, .colGradient1]),
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(12)
                        .shadow(color: .colAccent.opacity(0.3), radius: 4, x: 0, y: 2)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal)
                }


                } else {
                    // === NO BUDGET SET MESSAGE ===
                    Text("No budget set")
                        .font(.title)
                        .foregroundColor(.colEmptyStateText)
                        .padding(.top, 100)
                }
                
                // Add bottom padding for safe scrolling
                Color.clear.frame(height: 100)
            }
            .padding(.horizontal)
        }
        .background(Color.colBackground.ignoresSafeArea(.container, edges: .top))
        .onChange(of: isActiveTab) { isActive in
            if !isActive {
                // Tab switched away - reset after tiny delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    showElements = false
                }
            } else {
                // Tab became active - reset then animate in
                showElements = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation {
                        showElements = true
                    }
                }
            }
        }
        .onAppear {
            if isActiveTab {
                // Reset state immediately without animation
                showElements = false
                selectedExpenseForDetail = nil
                selectedCategoryForDetail = nil

                // Small delay to ensure clean reset, then animate in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    withAnimation {
                        showElements = true
                    }
                }

                // Set global background color to prevent white flashes during sheet transitions
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let window = windowScene.windows.first {
                    window.backgroundColor = UIColor(Color.colBackground)
                }
            }
        }
        .fullScreenCover(item: $selectedExpenseForDetail, onDismiss: {
            // Explicitly clear the selected expense to prevent state issues
            selectedExpenseForDetail = nil
        }) { expense in
            TransactionDetailView(
                dataManager: dataManager,
                expense: expense,
                allExpenses: dataManager.currentPeriodExpenses.sorted(by: { $0.date > $1.date }),
                isPresented: Binding(
                    get: { selectedExpenseForDetail != nil },
                    set: { if !$0 { selectedExpenseForDetail = nil } }
                ),
                parentCategory: nil
            )
        }
        .fullScreenCover(isPresented: $showingCategoryDetail, onDismiss: {
            // Clear the selected category when dismissed
            selectedCategoryForDetail = nil
        }) {
            CircleExpansionView(dataManager: dataManager, initialCategory: selectedCategoryForDetail, dateRange: nil, historicalBudget: nil)
        }
        .sheet(isPresented: $showingBudgetEdit) {
            BudgetEditView(dataManager: dataManager, isPresented: $showingBudgetEdit)
        }
        .sheet(isPresented: $showingSpendingView) {
            SpendingGraphView(dataManager: dataManager)
        }
        .fullScreenCover(isPresented: $showingAllExpenses) {
            AllExpensesView(dataManager: dataManager)
        }
        .sheet(isPresented: $showingSpendingGraph) {
            SpendingGraphView(dataManager: dataManager)
        }
        .sheet(isPresented: $showingRecurringExpenses) {
            RecurringExpensesView(dataManager: dataManager)
        }
        .fullScreenCover(item: $selectedCategoryForAnalytics) { category in
            CategoryAnalyticsView(dataManager: dataManager, category: category)
        }
    }

    // Helper function to abbreviate large amounts
    private func abbreviateAmount(_ amount: Double) -> String {
        if amount >= 1_000_000_000 {
            return String(format: "$%.1fB", amount / 1_000_000_000).replacingOccurrences(of: ".0B", with: "B")
        } else if amount >= 1_000_000 {
            return String(format: "$%.1fM", amount / 1_000_000).replacingOccurrences(of: ".0M", with: "M")
        } else if amount >= 1_000 {
            return String(format: "$%.1fK", amount / 1_000).replacingOccurrences(of: ".0K", with: "K")
        } else {
            return String(format: "$%.2f", amount)
        }
    }
}
