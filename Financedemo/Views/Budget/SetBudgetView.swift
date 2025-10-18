import SwiftUI

// MARK: - Set Budget Screen - INITIAL SETUP SCREEN
struct SetBudgetView: View {
    @ObservedObject var dataManager: BudgetDataManager
    @State private var budgetAmount: String = ""      // User input for budget amount
    @State private var showingAlert = false           // Controls error alert display
    @State private var showCards = false              // Controls card entrance animation
    @State private var showingCustomNumberPad = false // Controls custom number pad
    @State private var showingApplyToAllMonthsAlert = false // Ask about applying to all months
    @State private var pendingBudgetAmount: Double? = nil // Store pending budget change
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ZStack {
            VStack(spacing: 30) {
                // === BACK BUTTON (only show when editing) ===
                if dataManager.budget != nil {
                    HStack {
                        Button(action: {
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            Image(systemName: "arrow.left.circle.fill")
                                .font(.system(size: 32))
                                .foregroundColor(.colAccent)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                } else {
                    // === TOP SPACING ===
                    Color.clear.frame(height: 80) // Space for fixed logo
                }

                    // === HEADER SECTION WITH ANIMATED ENTRANCE ===
                    VStack(spacing: 20) {
                        // Wallet icon to match app style
                        Circle()
                            .fill(Color.colAccent.opacity(0.15))
                            .frame(width: 100, height: 100)
                            .overlay(
                                Image(systemName: "banknote")
                                    .font(.system(size: 40))
                                    .foregroundColor(.colAccent)
                            )
                            .scaleEffect(1.0)
                            .opacity(1.0)
                            .animation(.spring(response: 1.0, dampingFraction: 0.6, blendDuration: 0.3).delay(0.1), value: true)

                        // Main heading text
                        Text(dataManager.budget == nil ? "Set Your Budget" : "Edit Budget")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.colPrimaryText)
                            .multilineTextAlignment(.center)

                        // Subtitle text
                        Text("Set your monthly spending limit")
                            .font(.subheadline)
                            .foregroundColor(.colSecondaryText)
                    }

                    // === BUDGET AMOUNT CARD ===
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Monthly Budget")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.colPrimaryText)

                        Button(action: {
                            showingCustomNumberPad = true
                        }) {
                            HStack {
                                Text("$")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.colSecondaryText)

                                Text(budgetAmount.isEmpty ? "0.00" : budgetAmount)
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(.colPrimaryText)

                                Spacer()
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.colInputBackground)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.colCardBackground)
                            .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                    )
                    .opacity(showCards ? 1.0 : 0.0)
                    .offset(y: showCards ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.1), value: showCards)

                    // === SET BUDGET BUTTON WITH BOUNCE ANIMATION ===
                    Button(action: setBudget) {
                        Text(dataManager.budget == nil ? "Set Budget!" : "Update Budget")
                            .font(.headline)
                            .foregroundColor(.colOnAccent)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.colAccent)
                            .cornerRadius(12)
                    }
                    .disabled(budgetAmount.isEmpty) // Button disabled if amount field empty
                    .opacity(showCards ? 1.0 : 0.0)
                    .offset(y: showCards ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.2), value: showCards)
                    
                Spacer() // Pushes content to top
            }
            // === SCREEN STYLING ===
            .padding(.horizontal)
            .padding(.bottom)
            .frame(maxWidth: .infinity, maxHeight: .infinity) // Fill available space
            .background(Color.colBackground) // Screen background
            .safeAreaInset(edge: .top) {
                Color.clear.frame(height: 0) // Respects safe area for camera/status bar
            }
            // === TRIGGER DRAMATIC ENTRANCE ANIMATIONS ===
            .onAppear {
                print("\n[SetBudgetView] onAppear - View loaded")
                // Load existing budget if editing
                if let existingBudget = dataManager.budget {
                    print("[SetBudgetView] Loading existing budget: $\(existingBudget.amount)")
                    budgetAmount = String(format: "%.2f", existingBudget.amount)
                } else {
                    print("[SetBudgetView] No existing budget found")
                }
                withAnimation {
                    showCards = true
                }
            }
            // === ERROR ALERT ===
            .alert("Invalid Amount", isPresented: $showingAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Please enter a valid amount greater than $0")
                    .foregroundColor(.colPrimaryText)
            }
            // === APPLY TO ALL MONTHS ALERT ===
            .alert("Apply to All Months?", isPresented: $showingApplyToAllMonthsAlert) {
                Button("This Month Only", role: .cancel) {
                    if let amount = pendingBudgetAmount {
                        applyBudgetChange(amount, applyToAllMonths: false)
                    }
                }
                Button("All Previous Months") {
                    if let amount = pendingBudgetAmount {
                        applyBudgetChange(amount, applyToAllMonths: true)
                    }
                }
            } message: {
                Text("Would you like to apply this budget change to all previous months, or just this month forward?")
            }

            // === CUSTOM NUMBER PAD OVERLAY ===
            if showingCustomNumberPad {
                CustomNumberPad(
                    text: $budgetAmount,
                    isPresented: $showingCustomNumberPad,
                    onDismiss: {
                        showingCustomNumberPad = false
                    }
                )
                .zIndex(1000)
            }
        }
    }

    // === BUDGET VALIDATION AND CREATION ===
    private func setBudget() {
        print("\n[SetBudgetView] setBudget() called")
        print("[SetBudgetView] budgetAmount = \(budgetAmount)")

        // Validate amount is a positive number
        guard let amount = Double(budgetAmount), amount > 0 else {
            print("[SetBudgetView] Invalid amount, showing alert")
            showingAlert = true // Show error alert
            return
        }

        print("[SetBudgetView] Valid amount: $\(amount)")

        // If editing existing budget, ask about applying to all months
        if dataManager.budget != nil {
            print("[SetBudgetView] Existing budget found, showing alert")
            pendingBudgetAmount = amount
            showingApplyToAllMonthsAlert = true
        } else {
            // First time setting budget, just create it
            print("[SetBudgetView] First time setting budget")
            dataManager.setBudget(amount, period: .monthly)
        }
    }

    private func applyBudgetChange(_ amount: Double, applyToAllMonths: Bool) {
        print("\n[SetBudgetView] applyBudgetChange called")
        print("[SetBudgetView] amount: $\(amount)")
        print("[SetBudgetView] applyToAllMonths: \(applyToAllMonths)")

        // Update budget with the user's choice
        dataManager.setBudget(amount, period: .monthly, applyToAllMonths: applyToAllMonths)

        print("[SetBudgetView] Dismissing view")
        // Dismiss
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Preview
#if DEBUG
struct SetBudgetView_Previews: PreviewProvider {
    static var previews: some View {
        SetBudgetView(dataManager: BudgetDataManager())
            .previewDisplayName("Set Budget Screen")
    }
}
#endif