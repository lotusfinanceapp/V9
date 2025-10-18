import SwiftUI

// MARK: - Theme Manager - HANDLES APP COLOR THEMES
class ThemeManager: ObservableObject {
    @Published var currentTheme: AppTheme = .lotus
    @Published var themeUpdateTrigger = 0 // Force UI updates
    
    enum AppTheme: String, CaseIterable, Identifiable {
        case lotus = "Light Mode"
        case midnight = "Midnight Dark"

        var id: String { self.rawValue }

        var displayName: String {
            return self.rawValue
        }

        var description: String {
            switch self {
            case .lotus:
                return "Light theme with soft colors"
            case .midnight:
                return "Dark theme with blue accents"
            }
        }

        var previewColors: [Color] {
            switch self {
            case .lotus:
                return [Color(hex: "#7DB87D"), Color(hex: "#F2C2D4"), Color(hex: "#A8D5A8")]
            case .midnight:
                return [Color(hex: "#1A1A1A"), Color(hex: "#42A5F5"), Color(hex: "#2C2C2C")]
            }
        }
    }
    
    init() {
        loadTheme()
        // Force immediate UI update
        themeUpdateTrigger += 1
        // Set initial window background
        DispatchQueue.main.async {
            self.updateWindowBackground()
            // Post notification for immediate theme application
            NotificationCenter.default.post(name: NSNotification.Name("ThemeChanged"), object: nil)
        }
    }
    
    func setTheme(_ theme: AppTheme) {
        currentTheme = theme
        saveTheme()
        // Apply theme colors to Color extension
        Color.applyTheme(theme)

        // Update window background immediately
        updateWindowBackground()

        // Configure TextField placeholder appearance
        configureTextFieldAppearance()

        // Force UI update by incrementing trigger
        themeUpdateTrigger += 1

        // Force UI update by posting notification
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: NSNotification.Name("ThemeChanged"), object: nil)
        }
    }
    
    // Update window background to match current theme
    private func updateWindowBackground() {
        DispatchQueue.main.async {
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                for window in windowScene.windows {
                    window.backgroundColor = UIColor(Color.colBackground)
                }
            }
        }
    }
    
    private func saveTheme() {
        UserDefaults.standard.set(currentTheme.rawValue, forKey: "selectedTheme")
    }
    
    private func loadTheme() {
        if let savedTheme = UserDefaults.standard.string(forKey: "selectedTheme"),
           let theme = AppTheme(rawValue: savedTheme) {
            currentTheme = theme
            Color.applyTheme(theme)
        } else {
            // Apply default theme if no saved theme
            Color.applyTheme(currentTheme)
        }
        // Configure TextField placeholder appearance
        configureTextFieldAppearance()
    }

    // Configure TextField placeholder text color based on current theme
    private func configureTextFieldAppearance() {
        DispatchQueue.main.async {
            UITextField.appearance().attributedPlaceholder = NSAttributedString(
                string: "",
                attributes: [
                    .foregroundColor: UIColor(Color.colSecondaryText.opacity(0.6))
                ]
            )
        }
    }
}