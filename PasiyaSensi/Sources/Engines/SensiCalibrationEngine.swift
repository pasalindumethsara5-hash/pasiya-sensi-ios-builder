import Foundation
import UIKit
import SwiftUI

// MARK: - Real Biomechanical Touch Calibration & Free Fire Sensitivity Formula Engine
final class SensiCalibrationEngine: ObservableObject {
    static let shared = SensiCalibrationEngine()
    
    @Published var selectedVariant: GameVariant = .freeFire {
        didSet { regenerateBuiltInPresets() }
    }
    @Published var selectedScale: SensiScaleMode = .scale200
    @Published var selectedPlaystyle: PlaystylePreset = .oneTapHeadshot {
        didSet { regenerateBuiltInPresets() }
    }
    
    @Published private(set) var builtInPresets: [SensiProfile] = []
    @Published private(set) var vaultCustomPresets: [SensiProfile] = []
    @Published var activePresetIndex: Int = 0
    
    // Real measured swipe telemetry from Calibration Pad
    @Published private(set) var dragSamples: [TouchDragSample] = []
    @Published private(set) var measuredAvgVelocityPtSec: Double = 0
    @Published private(set) var measuredAngleStabilityPercent: Double = 0
    @Published private(set) var measuredTouchLatencyMs: Double = 0
    @Published private(set) var isCalibratedByThumb: Bool = false
    
    private let hardware: DeviceHardwareSpec
    
    private init() {
        self.hardware = SystemTelemetryEngine.shared.hardwareSpec
        self.vaultCustomPresets = SecurityShield.shared.loadEncryptedProfiles()
        regenerateBuiltInPresets()
    }
    
    var currentActiveProfile: SensiProfile {
        if activePresetIndex < builtInPresets.count {
            return builtInPresets[activePresetIndex]
        }
        let vaultIdx = activePresetIndex - builtInPresets.count
        if vaultIdx >= 0 && vaultIdx < vaultCustomPresets.count {
            return vaultCustomPresets[vaultIdx]
        }
        return builtInPresets.first ?? computeFormulaProfile(
            presetSlot: 1,
            userVelocityPtSec: nil,
            angleErrorDeg: nil,
            thumbRadiusMM: nil
        )
    }
    
    // MARK: - 1. Generate 3 Hardware-Tuned Presets (Preset 1: Aggressive, Preset 2: Precision, Preset 3: Recoil Lock)
    func regenerateBuiltInPresets() {
        let p1 = computeFormulaProfile(
            presetSlot: 1,
            userVelocityPtSec: isCalibratedByThumb ? measuredAvgVelocityPtSec : nil,
            angleErrorDeg: nil,
            thumbRadiusMM: nil
        )
        let p2 = computeFormulaProfile(
            presetSlot: 2,
            userVelocityPtSec: isCalibratedByThumb ? measuredAvgVelocityPtSec * 1.08 : nil,
            angleErrorDeg: nil,
            thumbRadiusMM: nil
        )
        let p3 = computeFormulaProfile(
            presetSlot: 3,
            userVelocityPtSec: isCalibratedByThumb ? measuredAvgVelocityPtSec * 0.92 : nil,
            angleErrorDeg: nil,
            thumbRadiusMM: nil
        )
        self.builtInPresets = [p1, p2, p3]
        if activePresetIndex >= (builtInPresets.count + vaultCustomPresets.count) {
            activePresetIndex = 0
        }
    }
    
    // MARK: - 2. Real Ballistic Sensitivity Formula f(x)
    func computeFormulaProfile(
        presetSlot: Int,
        userVelocityPtSec: Double?,
        angleErrorDeg: Double?,
        thumbRadiusMM: Double?
    ) -> SensiProfile {
        // Step A: Hardware Screen Density & Touch Polling Baseline
        // Lower PPI (326 PPI e.g. iPhone XR/11/8/SE) needs higher angular multiplier than 460 PPI OLED
        let ppiFactor = (460.0 - hardware.screenPPI) * 0.065 // +8.7 on 326 PPI, 0 on 460 PPI
        let touchHzBonus = hardware.nativeTouchHz >= 240 ? -3.0 : 4.5 // 120Hz touch needs slightly higher curve boost
        let lowEndRamBoost = hardware.isLowEndDevice ? 5.0 : 0.0 // Compensates micro-frame drag latency
        
        // Step B: Playstyle Base Vector (0 - 200 scale)
        var baseGeneral: Double
        var baseRedDot: Double
        var base2x: Double
        var base4x: Double
        var baseSniper: Double
        var baseFreeLook: Double
        var fireSize: Int
        var cursorSpeed: Int
        var gainPct: Int
        
        switch selectedPlaystyle {
        case .oneTapHeadshot:
            baseGeneral = 191; baseRedDot = 186; base2x = 176; base4x = 162; baseSniper = 118; baseFreeLook = 170
            fireSize = 48; cursorSpeed = 116; gainPct = 19
        case .rushSMG:
            baseGeneral = 186; baseRedDot = 180; base2x = 172; base4x = 158; baseSniper = 112; baseFreeLook = 178
            fireSize = 51; cursorSpeed = 110; gainPct = 16
        case .balancedPro:
            baseGeneral = 181; baseRedDot = 174; base2x = 166; base4x = 152; baseSniper = 108; baseFreeLook = 160
            fireSize = 52; cursorSpeed = 104; gainPct = 14
        case .sniperKing:
            baseGeneral = 184; baseRedDot = 172; base2x = 168; base4x = 164; baseSniper = 142; baseFreeLook = 165
            fireSize = 50; cursorSpeed = 108; gainPct = 15
        }
        
        // Free Fire MAX has slightly heavier camera smoothing at Ultra graphics (+3 compensation)
        let variantAdjust = (selectedVariant == .freeFireMax) ? 3.0 : 0.0
        
        // Step C: Live Thumb Biomechanical Velocity Adaptation (if calibrated on our 120Hz Pad!)
        var velocityAdjust = 0.0
        if let vel = userVelocityPtSec, vel > 150 {
            // Ideal Free Fire One-Tap drag speed is ~1,450 pt/s.
            // Slower thumb (<1,200 pt/s) -> boost sensitivity so crosshair still reaches skull hitbox.
            // Ultra-fast thumb (>1,950 pt/s) -> slightly tame Red Dot to prevent sky-overdrag!
            let normalizedDelta = (1450.0 - vel) / 95.0
            velocityAdjust = min(11.0, max(-12.0, normalizedDelta))
            gainPct += 5 // Real thumb-calibrated bonus precision!
            
            if vel > 1900 {
                fireSize = min(56, fireSize + 3) // Slightly larger fire button stabilizes hyper-fast flicks
            } else if vel < 1100 {
                fireSize = max(43, fireSize - 3) // Smaller button unlocks extra upward drag runway
            }
        }
        
        if let angleErr = angleErrorDeg, angleErr > 9.0 {
            // Thumb drags diagonally -> slightly lower Red Dot sticky breakaway so aim-assist stays locked
            baseRedDot -= 4.0
        }
        
        if let radius = thumbRadiusMM, radius > 0 {
            let radiusAdjust = Int(((radius - 5.5) * 1.8).rounded())
            fireSize = min(58, max(42, fireSize + radiusAdjust))
        }
        
        // Step D: Preset Slot Variation (Preset 1 = Pure One-Tap, Preset 2 = Speed Flick, Preset 3 = Recoil Lock)
        let slotDelta: Double
        let slotTitle: String
        switch presetSlot {
        case 1:
            slotDelta = 0.0
            slotTitle = isCalibratedByThumb ? "Thumb AI #1" : "Preset 1 • Headshot"
        case 2:
            slotDelta = 5.0
            cursorSpeed = min(120, cursorSpeed + 4)
            slotTitle = "Preset 2 • Ultra Fast"
        default:
            slotDelta = -6.0
            fireSize = min(56, fireSize + 2)
            slotTitle = "Preset 3 • Zero Recoil"
        }
        
        let totalShift = ppiFactor + touchHzBonus + lowEndRamBoost + variantAdjust + velocityAdjust + slotDelta
        
        func clampSensi(_ v: Double) -> Int {
            min(200, max(65, Int(v.rounded())))
        }
        
        // Optimal Y-axis fire button placement based on screen aspect ratio
        let screenHeight = max(UIScreen.main.bounds.height, UIScreen.main.bounds.width)
        let fireYPercent = screenHeight >= 840 ? 23 : 20
        
        return SensiProfile(
            name: slotTitle,
            deviceModel: hardware.marketingName,
            playstyle: selectedPlaystyle,
            gameVariant: selectedVariant,
            general200: clampSensi(baseGeneral + totalShift),
            redDot200: clampSensi(baseRedDot + totalShift * 0.92),
            scope2x200: clampSensi(base2x + totalShift * 0.85),
            scope4x200: clampSensi(base4x + totalShift * 0.78),
            sniperScope200: clampSensi(baseSniper + (slotDelta * 0.5)),
            freeLook200: clampSensi(baseFreeLook + (slotDelta * 0.6)),
            fireButtonSizePercent: fireSize,
            fireButtonYPositionPercent: fireYPercent,
            iosGlidingCursorSpeed: cursorSpeed,
            iosTouchHoldDuration: 0.10,
            estimatedSensitivityGain: min(32, max(12, gainPct))
        )
    }
    
    // MARK: - 3. Record Live Touch Drag Sample from Calibration Pad
    func recordCalibrationSwipe(_ sample: TouchDragSample) {
        var list = dragSamples
        list.append(sample)
        if list.count > 5 {
            list.removeFirst()
        }
        self.dragSamples = list
        
        let avgVel = list.map(\.velocityPointsPerSec).reduce(0, +) / Double(list.count)
        let avgAngleErr = list.map(\.verticalAngleErrorDeg).reduce(0, +) / Double(list.count)
        let avgLatency = list.map(\.touchLatencyMs).reduce(0, +) / Double(list.count)
        let avgRadius = list.map(\.contactRadiusMM).reduce(0, +) / Double(list.count)
        
        self.measuredAvgVelocityPtSec = avgVel
        self.measuredAngleStabilityPercent = max(50.0, min(99.8, 100.0 - (avgAngleErr * 2.1)))
        self.measuredTouchLatencyMs = avgLatency
        
        if list.count >= 3 {
            self.isCalibratedByThumb = true
            let custom = computeFormulaProfile(
                presetSlot: 1,
                userVelocityPtSec: avgVel,
                angleErrorDeg: avgAngleErr,
                thumbRadiusMM: avgRadius
            )
            var updatedCustom = custom
            updatedCustom.name = "My Thumb AI (\(Int(avgVel)) pt/s)"
            saveProfileToEncryptedVault(updatedCustom)
            regenerateBuiltInPresets()
        }
    }
    
    func resetCalibration() {
        dragSamples.removeAll()
        isCalibratedByThumb = false
        measuredAvgVelocityPtSec = 0
        measuredAngleStabilityPercent = 0
        regenerateBuiltInPresets()
    }
    
    // MARK: - 4. Encrypted Custom Vault Persistence
    func saveProfileToEncryptedVault(_ profile: SensiProfile) {
        var current = vaultCustomPresets
        if let existingIdx = current.firstIndex(where: { $0.name == profile.name }) {
            current[existingIdx] = profile
        } else {
            current.insert(profile, at: 0)
        }
        self.vaultCustomPresets = current
        try? SecurityShield.shared.saveEncryptedProfiles(current)
    }
    
    func deleteVaultProfile(_ profile: SensiProfile) {
        vaultCustomPresets.removeAll { $0.id == profile.id }
        try? SecurityShield.shared.saveEncryptedProfiles(vaultCustomPresets)
        activePresetIndex = 0
    }
    
    // MARK: - 5. Weapon-Specific Drag & Recoil Matrix
    static let weaponSpecs: [WeaponDragSpec] = [
        WeaponDragSpec(
            weaponName: "M1887 (One-Tap)",
            category: "Shotgun",
            optimalFireButton: 47,
            dragVelocityLabel: "Fast J-Curve Flick",
            dragPattern: "J-Shape Down-to-Up (Start below hip level)",
            redDotOffset: +4,
            tipSinhala: "Enemy ලඟදි Fire Button එක යටට පොඩ්ඩක් ඇදලා එකපාරට උඩට J-shape එකට drag කරන්න (47% Button).",
            tipEnglish: "Pull Fire Button slightly down then snap sharply upward in a J-curve when crosshair is chest-level."
        ),
        WeaponDragSpec(
            weaponName: "Desert Eagle",
            category: "Pistol One-Tap",
            optimalFireButton: 45,
            dragVelocityLabel: "Medium-Fast Straight Drag",
            dragPattern: "Pure 90° Vertical Straight Snap",
            redDotOffset: +2,
            tipSinhala: "Crosshair එක සුදු පාටින් (chest ගාව) තියලා කෙලින්ම 90° උඩට medium speed එකෙන් drag කරන්න.",
            tipEnglish: "Place white crosshair just beside shoulder/chest and drag strictly 90° straight up without over-flicking."
        ),
        WeaponDragSpec(
            weaponName: "Woodpecker / AC80",
            category: "Marksman",
            optimalFireButton: 49,
            dragVelocityLabel: "Short Micro-Flick",
            dragPattern: "Short 1.2cm Controlled Upward Tap",
            redDotOffset: -3,
            tipSinhala: "දිගටම ඇදගෙන යන්න එපා — පොඩි micro-drag එකකින් කෙලින්ම Red Number වදිනවා!",
            tipEnglish: "Avoid long drags — a crisp 1.2cm micro-flick locks straight onto the head hitbox."
        ),
        WeaponDragSpec(
            weaponName: "MP40 / UMP",
            category: "SMG Rush",
            optimalFireButton: 52,
            dragVelocityLabel: "Progressive Sustained Drag",
            dragPattern: "Smooth Continuous Upward Hold (3 Bullets -> Head)",
            redDotOffset: +3,
            tipSinhala: "පළවෙනි උණ්ඩ 3 body වැදිලා 4 වෙනි එක කෙලින්ම head යන්න එක දිගට smooth ව උඩට drag කරන්න.",
            tipEnglish: "Maintain steady upward thumb velocity through bullets 1-4 to walk aim-assist cleanly into the skull."
        ),
        WeaponDragSpec(
            weaponName: "AK47 / Scar / Groza",
            category: "AR Mid-Long",
            optimalFireButton: 53,
            dragVelocityLabel: "2x/4x Burst Drag",
            dragPattern: "4-Bullet Burst + Reset Recoil Bloom",
            redDotOffset: -2,
            tipSinhala: "උණ්ඩ 4-5 ගහලා තත්පර 0.15 අතෑරලා ආයේ drag කරන්න — එතකොට recoil bloom 0% වෙනවා!",
            tipEnglish: "Fire 4-5 round bursts with upward drag, reset 0.15s to collapse AR bloom, and re-snap."
        ),
        WeaponDragSpec(
            weaponName: "Double AWM / M82B",
            category: "Sniper",
            optimalFireButton: 50,
            dragVelocityLabel: "Quick-Scope + Switch",
            dragPattern: "Fire -> Quick Weapon Switch (<80ms) -> Scope",
            redDotOffset: 0,
            tipSinhala: "මැද Emote පොඩි icon එකක් crosshair එක විදිහට තියාගෙන Quick Switch button එක 65% දාගන්න.",
            tipEnglish: "Center your pet/emote icon on HUD as a permanent hip-reticle and place Quick-Switch within thumb reach."
        )
    ]
    
    // MARK: - 6. Pro Claw HUD Blueprint Coordinates
    static func hudNodes(for type: ClawHUDType, fireSize: Int) -> [HUDControlNode] {
        switch type {
        case .twoFinger:
            return [
                HUDControlNode(label: "Joystick", shortCode: "MOVE", xPercent: 0.16, yPercent: 0.76, sizePercent: 42, colorHex: PasiyaTheme.cyberCyan),
                HUDControlNode(label: "Gloo Wall", shortCode: "GLOO", xPercent: 0.30, yPercent: 0.84, sizePercent: 72, colorHex: PasiyaTheme.gold),
                HUDControlNode(label: "Right Fire (Drag)", shortCode: "FIRE", xPercent: 0.82, yPercent: 0.77, sizePercent: fireSize, colorHex: PasiyaTheme.crimson),
                HUDControlNode(label: "Crouch (Sit-Up)", shortCode: "CROUCH", xPercent: 0.90, yPercent: 0.88, sizePercent: 62, colorHex: PasiyaTheme.neonOrange),
                HUDControlNode(label: "Jump", shortCode: "JUMP", xPercent: 0.92, yPercent: 0.60, sizePercent: 60, colorHex: PasiyaTheme.matrixGreen),
                HUDControlNode(label: "Scope", shortCode: "SCOPE", xPercent: 0.80, yPercent: 0.50, sizePercent: 58, colorHex: PasiyaTheme.cyberCyan)
            ]
        case .threeFinger:
            return [
                HUDControlNode(label: "Left Fire / Gloo (Index)", shortCode: "L-FIRE", xPercent: 0.14, yPercent: 0.22, sizePercent: 68, colorHex: PasiyaTheme.crimson),
                HUDControlNode(label: "Quick Switch (Index)", shortCode: "SWITCH", xPercent: 0.27, yPercent: 0.24, sizePercent: 65, colorHex: PasiyaTheme.gold),
                HUDControlNode(label: "Joystick", shortCode: "MOVE", xPercent: 0.16, yPercent: 0.78, sizePercent: 40, colorHex: PasiyaTheme.cyberCyan),
                HUDControlNode(label: "Gloo Wall", shortCode: "GLOO", xPercent: 0.32, yPercent: 0.82, sizePercent: 78, colorHex: PasiyaTheme.gold),
                HUDControlNode(label: "Main Drag Fire", shortCode: "FIRE", xPercent: 0.81, yPercent: 0.76, sizePercent: fireSize, colorHex: PasiyaTheme.crimson),
                HUDControlNode(label: "Crouch", shortCode: "CROUCH", xPercent: 0.91, yPercent: 0.86, sizePercent: 64, colorHex: PasiyaTheme.neonOrange),
                HUDControlNode(label: "Jump", shortCode: "JUMP", xPercent: 0.91, yPercent: 0.58, sizePercent: 62, colorHex: PasiyaTheme.matrixGreen)
            ]
        case .fourFinger:
            return [
                HUDControlNode(label: "Left Index (Gloo/L-Fire)", shortCode: "GLOO", xPercent: 0.13, yPercent: 0.20, sizePercent: 75, colorHex: PasiyaTheme.gold),
                HUDControlNode(label: "Right Index (Scope/Jump)", shortCode: "SCOPE", xPercent: 0.86, yPercent: 0.20, sizePercent: 72, colorHex: PasiyaTheme.cyberCyan),
                HUDControlNode(label: "Right Index Jump", shortCode: "JUMP", xPercent: 0.74, yPercent: 0.24, sizePercent: 66, colorHex: PasiyaTheme.matrixGreen),
                HUDControlNode(label: "Joystick", shortCode: "MOVE", xPercent: 0.16, yPercent: 0.78, sizePercent: 38, colorHex: PasiyaTheme.cyberCyan),
                HUDControlNode(label: "Quick Switch", shortCode: "SWITCH", xPercent: 0.30, yPercent: 0.74, sizePercent: 68, colorHex: PasiyaTheme.neonOrange),
                HUDControlNode(label: "Main Drag Fire", shortCode: "FIRE", xPercent: 0.80, yPercent: 0.76, sizePercent: fireSize, colorHex: PasiyaTheme.crimson),
                HUDControlNode(label: "Crouch (Instant Gloo)", shortCode: "CROUCH", xPercent: 0.68, yPercent: 0.84, sizePercent: 68, colorHex: PasiyaTheme.neonOrange)
            ]
        }
    }
}
