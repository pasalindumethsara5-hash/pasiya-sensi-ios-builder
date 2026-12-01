import SwiftUI
import UIKit

// MARK: - Esports Cyberpunk Red & Gold Theme
enum PasiyaTheme {
    static let bgPrimary = Color(red: 0.04, green: 0.04, blue: 0.06)
    static let bgCard = Color(red: 0.09, green: 0.09, blue: 0.13)
    static let bgCardElevated = Color(red: 0.13, green: 0.11, blue: 0.17)
    
    static let crimson = Color(red: 1.00, green: 0.14, blue: 0.24)
    static let neonOrange = Color(red: 1.00, green: 0.45, blue: 0.10)
    static let gold = Color(red: 1.00, green: 0.78, blue: 0.18)
    static let cyberCyan = Color(red: 0.08, green: 0.88, blue: 0.96)
    static let matrixGreen = Color(red: 0.12, green: 0.94, blue: 0.52)
    
    static let textPrimary = Color.white
    static let textSecondary = Color(white: 0.72)
    static let textMuted = Color(white: 0.48)
    
    static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [crimson, neonOrange, gold],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    static var dangerToSafeGradient: LinearGradient {
        LinearGradient(
            colors: [matrixGreen, cyberCyan, gold, crimson],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    static var boostButtonGradient: LinearGradient {
        LinearGradient(
            colors: [Color(red: 0.98, green: 0.12, blue: 0.24), Color(red: 1.0, green: 0.52, blue: 0.08)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Reusable Glassmorphic Esports Card Modifier
struct EsportsCardModifier: ViewModifier {
    var borderColor: Color = PasiyaTheme.crimson.opacity(0.35)
    var glowRadius: CGFloat = 8
    
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(PasiyaTheme.bgCard.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [borderColor, borderColor.opacity(0.12), Color.white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    )
                    .shadow(color: borderColor.opacity(0.18), radius: glowRadius, x: 0, y: 4)
            )
    }
}

extension View {
    func esportsCard(borderColor: Color = PasiyaTheme.crimson.opacity(0.35), glow: CGFloat = 8) -> some View {
        modifier(EsportsCardModifier(borderColor: borderColor, glowRadius: glow))
    }
}

// MARK: - Tactile Haptic Engine
enum Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
    
    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}

// MARK: - Bilingual Helper (Sinhala/Singlish + English)
struct L10n {
    static func t(_ lang: AppLanguage, si: String, en: String) -> String {
        lang == .sinhala ? si : en
    }
}
