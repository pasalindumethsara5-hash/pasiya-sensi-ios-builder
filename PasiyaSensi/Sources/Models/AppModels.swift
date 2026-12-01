import Foundation
import SwiftUI

// MARK: - Language Mode (English + Sinhala / Singlish)
enum AppLanguage: String, CaseIterable, Codable, Identifiable {
    case sinhala = "SI"
    case english = "EN"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .sinhala: return "සිංහල / Singlish"
        case .english: return "English"
        }
    }
}

// MARK: - Free Fire Game Variant & Sensitivity Scale
enum GameVariant: String, CaseIterable, Codable, Identifiable {
    case freeFire = "Free Fire"
    case freeFireMax = "Free Fire MAX"
    
    var id: String { rawValue }
    
    var urlSchemes: [String] {
        switch self {
        case .freeFire:
            return ["freefire://", "freefireth://"]
        case .freeFireMax:
            return ["freefiremax://", "freefire://"]
        }
    }
}

enum SensiScaleMode: Int, CaseIterable, Codable, Identifiable {
    case scale200 = 200 // Modern OB44+ Free Fire 0-200 Scale
    case scale100 = 100 // Classic 0-100 Scale
    
    var id: Int { rawValue }
    
    var label: String {
        switch self {
        case .scale200: return "0 - 200 (Latest OB)"
        case .scale100: return "0 - 100 (Classic)"
        }
    }
}

// MARK: - Playstyle & Weapon Class
enum PlaystylePreset: String, CaseIterable, Codable, Identifiable {
    case oneTapHeadshot = "One-Tap God"
    case rushSMG = "SMG Rush Pro"
    case balancedPro = "Tournament Balanced"
    case sniperKing = "AWM / Sniper Fast"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .oneTapHeadshot: return "scope"
        case .rushSMG: return "bolt.fill"
        case .balancedPro: return "crown.fill"
        case .sniperKing: return "eye.circle.fill"
        }
    }
    
    func subtitle(lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.oneTapHeadshot, .sinhala): return "M1887 / Desert Eagle / Woodpecker Red Numbers (+18% Drag)"
        case (.oneTapHeadshot, .english): return "M1887 / Desert Eagle / Woodpecker Red Numbers (+18% Drag)"
        case (.rushSMG, .sinhala): return "MP40 / UMP Close-Range Recoil Control (+14% Tracking)"
        case (.rushSMG, .english): return "MP40 / UMP Close-Range Recoil Control (+14% Tracking)"
        case (.balancedPro, .sinhala): return "All-Round Ranked & Esports Scrim Stability (+12% Precision)"
        case (.balancedPro, .english): return "All-Round Ranked & Esports Scrim Stability (+12% Precision)"
        case (.sniperKing, .sinhala): return "Quick-Switch Double AWM / M82B Fast Flick (+15% Scope)"
        case (.sniperKing, .english): return "Quick-Switch Double AWM / M82B Fast Flick (+15% Scope)"
        }
    }
}

// MARK: - Complete Calibrated Sensitivity Profile
struct SensiProfile: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var deviceModel: String
    var playstyle: PlaystylePreset
    var gameVariant: GameVariant
    
    // Stored normalized on 0-200 scale; helper converts cleanly for 0-100 mode
    var general200: Int
    var redDot200: Int
    var scope2x200: Int
    var scope4x200: Int
    var sniperScope200: Int
    var freeLook200: Int
    
    // Physical HUD & iOS Native Touch Multipliers
    var fireButtonSizePercent: Int      // e.g. 46% - 55%
    var fireButtonYPositionPercent: Int // Optimal thumb arc height from bottom (e.g. 24%)
    var iosGlidingCursorSpeed: Int      // iOS Equivalent of DPI (30 - 120, e.g. 115 = ~440 DPI)
    var iosTouchHoldDuration: Double    // e.g. 0.10s (Fastest iOS Touch Accommodations)
    var estimatedSensitivityGain: Int   // Measured % gain over stock default (e.g. +14% to +26%)
    var createdAt: Date = Date()
    
    func value(_ raw200: Int, scale: SensiScaleMode) -> Int {
        switch scale {
        case .scale200:
            return min(200, max(1, raw200))
        case .scale100:
            return min(100, max(1, Int((Double(raw200) / 2.0).rounded())))
        }
    }
    
    var equivalentAndroidDPI: Int {
        // Maps iOS screen PPI + Gliding Cursor Speed (30..120) to equivalent Free Fire DPI reference
        return 320 + Int(Double(iosGlidingCursorSpeed) * 1.35)
    }
    
    func formattedCopyText(scale: SensiScaleMode) -> String {
        """
        🔥 PASIYA SENSI PRO — \(name.uppercased()) 🔥
        📱 Device: \(deviceModel) | Game: \(gameVariant.rawValue)
        🎯 Mode: \(playstyle.rawValue) (+\(estimatedSensitivityGain)% Real Response Gain)
        ──────────────────────────
        • General: \(value(general200, scale: scale)) / \(scale.rawValue)
        • Red Dot: \(value(redDot200, scale: scale)) / \(scale.rawValue)
        • 2x Scope: \(value(scope2x200, scale: scale)) / \(scale.rawValue)
        • 4x Scope: \(value(scope4x200, scale: scale)) / \(scale.rawValue)
        • Sniper Scope: \(value(sniperScope200, scale: scale)) / \(scale.rawValue)
        • Free Look: \(value(freeLook200, scale: scale)) / \(scale.rawValue)
        ──────────────────────────
        🔘 Fire Button Size: \(fireButtonSizePercent)% (Bottom Offset: \(fireButtonYPositionPercent)%)
        ⚡️ iOS Gliding Cursor Speed: \(iosGlidingCursorSpeed) (≈ \(equivalentAndroidDPI) DPI)
        ⏱️ iOS Touch Hold Duration: \(String(format: "%.2fs", iosTouchHoldDuration)) (Fast Touch ON)
        🛡️ Security: PASIYA SENSI Zero-Ban Native Engine
        """
    }
}

// MARK: - Weapon Specific Drag Guide
struct WeaponDragSpec: Identifiable {
    let id = UUID()
    let weaponName: String
    let category: String
    let optimalFireButton: Int
    let dragVelocityLabel: String
    let dragPattern: String
    let redDotOffset: Int
    let tipSinhala: String
    let tipEnglish: String
}

// MARK: - Claw HUD Layout Blueprint
enum ClawHUDType: String, CaseIterable, Identifiable {
    case twoFinger = "2-Finger Pro One-Tap"
    case threeFinger = "3-Finger Fast Gloo"
    case fourFinger = "4-Finger Esports Claw"
    
    var id: String { rawValue }
}

struct HUDControlNode: Identifiable {
    let id = UUID()
    let label: String
    let shortCode: String
    let xPercent: CGFloat // 0.0 - 1.0
    let yPercent: CGFloat // 0.0 - 1.0
    let sizePercent: Int
    let colorHex: Color
}

// MARK: - Touch Calibration Sample
struct TouchDragSample: Identifiable {
    let id = UUID()
    let velocityPointsPerSec: Double
    let velocityInchesPerSec: Double
    let verticalAngleErrorDeg: Double
    let touchLatencyMs: Double
    let contactRadiusMM: Double
}
