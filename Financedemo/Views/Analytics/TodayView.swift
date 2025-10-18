import SwiftUI

// MARK: - Today View Component
struct TodayView: View {
    @ObservedObject var dataManager: BudgetDataManager
    @Binding var selectedTab: Int
    @State private var showingTodayExpenses = false
    @State private var currentDate = Date()

    private var todaySpending: Double {
        return todayExpenses.reduce(0) { $0 + $1.amount }
    }

    private var todayExpenses: [Expense] {
        let today = Calendar.current.startOfDay(for: currentDate)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today
        return dataManager.expenses.filter { expense in
            expense.date >= today && expense.date < tomorrow
        }
    }

    var body: some View {
        VStack(spacing: 12) {
                Text("Today's Spending")
                    .font(.title3)
                    .fontWeight(.medium)
                    .foregroundColor(.white.opacity(0.9))

                Text(todaySpending.formattedCurrency())
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundColor(.colOnAccent)

                // Add button
                Button(action: {
                    selectedTab = 3 // Switch to Log Expense tab
                }) {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 60, height: 60)
                        .overlay(
                            Image(systemName: "plus")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(Color.colAccent)
                        )
                        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                }
            }
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.colAccent.opacity(0.8),
                    Color.colAccent.opacity(0.5)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 8)
        .onTapGesture {
            showingTodayExpenses = true
        }
        .fullScreenCover(isPresented: $showingTodayExpenses) {
            TodayExpensesView(expenses: todayExpenses, dataManager: dataManager)
        }
    }
}
