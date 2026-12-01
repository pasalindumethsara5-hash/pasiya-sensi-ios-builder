import SwiftUI
import UIKit

struct SensiLabView: View {
    @ObservedObject var sensi: SensiCalibrationEngine
    let lang: AppLanguage
    
    @State private var copiedBanner = false
    @State private var fastTouchChecked = true
    @State private var glidingCursorChecked = true
    
    var body: some View {
        let profile = sensi.currentActiveProfile
        
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // 1. Header Card (Matches PERFECT HEADSHOT SENSI — IPHONE 16 PRO aesthetic)
                VStack(spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("PERFECT HEADSHOT SENSI")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(PasiyaTheme.crimson)
                                .tracking(1.1)
                            Text(profile.deviceModel.uppercased())
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("+\(profile.estimatedSensitivityGain)% GAIN")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(PasiyaTheme.matrixGreen))
                            Text(sensi.isCalibratedByThumb ? "Thumb AI Calibrated" : "Hardware Formula f(x)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(PasiyaTheme.gold)
                        }
                    }
                    
                    // Scale Selector (0-200 vs 0-100)
                    HStack(spacing: 8) {
                        ForEach(SensiScaleMode.allCases) { mode in
                            let isSelected = (sensi.selectedScale == mode)
                            Button {
                                Haptics.impact(.light)
                                sensi.selectedScale = mode
                            } label: {
                                Text("Scale: \(mode.label)")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(isSelected ? .white : PasiyaTheme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9)
                                            .fill(isSelected ? PasiyaTheme.crimson : Color.white.opacity(0.05))
                                    )
                            }
                        }
                    }
                }
                .esportsCard(borderColor: PasiyaTheme.crimson.opacity(0.55), glow: 10)
                
                // 2. Playstyle Mode Selector
                playstylePicker
                
                // 3. Preset Tabs (Preset 1 / Preset 2 / Preset 3 + Encrypted Vault Presets)
                presetTabsStrip
                
                // 4. 8-Tile Crimson Headshot Grid (General, Red Dot, 2x, 4x, Sniper, Free Look, Fire Button %, DPI/Speed)
                sensiNumbersGrid(profile: profile)
                
                // 5. COPY ALL SETTINGS Button
                Button {
                    UIPasteboard.general.string = profile.formattedCopyText(scale: sensi.selectedScale)
                    Haptics.notify(.success)
                    withAnimation { copiedBanner = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { copiedBanner = false }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: copiedBanner ? "checkmark.circle.fill" : "doc.on.doc.fill")
                        Text(copiedBanner
                             ? L10n.t(lang, si: "COPIED TO CLIPBOARD! (GAME එකට දාගන්න)", en: "ALL SETTINGS COPIED TO CLIPBOARD!")
                             : "COPY ALL SETTINGS")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .tracking(0.8)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(copiedBanner ? LinearGradient(colors: [PasiyaTheme.matrixGreen, PasiyaTheme.cyberCyan], startPoint: .leading, endPoint: .trailing) : PasiyaTheme.boostButtonGradient)
                            .shadow(color: PasiyaTheme.crimson.opacity(0.5), radius: 10, x: 0, y: 4)
                    )
                }
                
                // 6. Real iOS Native System Touch Multiplier ("2 Secret Settings" for +15% OS Touch Speed)
                iosNativeSecretTouchCard(profile: profile)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
    }
    
    // MARK: - Playstyle Selector
    private var playstylePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t(lang, si: "SELECT PLAYSTYLE FORMULA", en: "SELECT PLAYSTYLE FORMULA"))
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(PasiyaTheme.textMuted)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(PlaystylePreset.allCases) { mode in
                    let active = (sensi.selectedPlaystyle == mode)
                    Button {
                        Haptics.impact(.medium)
                        sensi.selectedPlaystyle = mode
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: mode.icon)
                                .foregroundColor(active ? PasiyaTheme.gold : PasiyaTheme.crimson)
                            Text(mode.rawValue)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(11)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(active ? PasiyaTheme.crimson.opacity(0.32) : PasiyaTheme.bgCard)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(active ? PasiyaTheme.gold : Color.white.opacity(0.08), lineWidth: 1.2)
                                )
                        )
                    }
                }
            }
            Text(sensi.selectedPlaystyle.subtitle(lang: lang))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(PasiyaTheme.gold)
        }
    }
    
    // MARK: - Preset Strip
    private var presetTabsStrip: some View {
        let allPresets = sensi.builtInPresets + sensi.vaultCustomPresets
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(allPresets.enumerated()), id: \.element.id) { idx, item in
                    let selected = (sensi.activePresetIndex == idx)
                    Button {
                        Haptics.impact(.light)
                        sensi.activePresetIndex = idx
                    } label: {
                        HStack(spacing: 5) {
                            if idx >= sensi.builtInPresets.count {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 10))
                            }
                            Text(item.name)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(selected ? .white : PasiyaTheme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(selected ? PasiyaTheme.crimson : PasiyaTheme.bgCard)
                                .overlay(Capsule().stroke(selected ? PasiyaTheme.gold : Color.white.opacity(0.1), lineWidth: 1))
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - 8-Tile Sensi Grid
    private func sensiNumbersGrid(profile: SensiProfile) -> some View {
        let sc = sensi.selectedScale
        let tiles: [(String, String, Color)] = [
            ("GENERAL", "\(profile.value(profile.general200, scale: sc))", PasiyaTheme.crimson),
            ("RED DOT", "\(profile.value(profile.redDot200, scale: sc))", PasiyaTheme.crimson),
            ("2X SCOPE", "\(profile.value(profile.scope2x200, scale: sc))", PasiyaTheme.neonOrange),
            ("4X SCOPE", "\(profile.value(profile.scope4x200, scale: sc))", PasiyaTheme.neonOrange),
            ("SNIPER / AWM", "\(profile.value(profile.sniperScope200, scale: sc))", PasiyaTheme.gold),
            ("FREE LOOK", "\(profile.value(profile.freeLook200, scale: sc))", PasiyaTheme.cyberCyan),
            ("FIRE BUTTON", "\(profile.fireButtonSizePercent)%", PasiyaTheme.matrixGreen),
            ("GLIDING / DPI", "\(profile.iosGlidingCursorSpeed) (\(profile.equivalentAndroidDPI))", PasiyaTheme.gold)
        ]
        
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(0..<tiles.count, id: \.self) { i in
                let tile = tiles[i]
                VStack(spacing: 6) {
                    Text(tile.0)
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(tile.2)
                        .tracking(0.9)
                    Text(tile.1)
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    
                    // Visual Progress Bar
                    if i < 6 {
                        let raw = Double(tile.1) ?? 100
                        let pct = raw / Double(sc.rawValue)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.08))
                                Capsule()
                                    .fill(LinearGradient(colors: [tile.2, PasiyaTheme.gold], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: g.size.width * CGFloat(min(1.0, max(0.05, pct))))
                            }
                        }
                        .frame(height: 5)
                        .padding(.horizontal, 12)
                    } else {
                        Text(i == 6 ? "Y-Offset: \(profile.fireButtonYPositionPercent)%" : "iOS Switch Speed")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(PasiyaTheme.textMuted)
                    }
                }
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tile.2.opacity(0.16), PasiyaTheme.bgCard],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(tile.2.opacity(0.38), lineWidth: 1.1)
                        )
                )
            }
        }
    }
    
    // MARK: - Real iOS System Touch Multiplier Card (2 Secret iOS Settings)
    private func iosNativeSecretTouchCard(profile: SensiProfile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "hand.point.up.braille.fill")
                    .foregroundColor(PasiyaTheme.crimson)
                Text(L10n.t(
                    lang,
                    si: "iOS NATIVE SECRET TOUCH BOOST (+15% REAL)",
                    en: "iOS NATIVE SECRET TOUCH BOOST (+15% REAL)"
                ))
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                Spacer()
            }
            
            Text(L10n.t(
                lang,
                si: "iPhone එකේ බොරු DPI නැතුව ඇත්තටම Touch Response සහ Drag Speed වැඩි වෙන්න Apple iOS Settings 2ක් තියෙනවා — මේ දෙක ON කරගන්න:",
                en: "Real iPhone OS-level touch responsiveness multipliers used by tournament iOS Free Fire players (Zero-Ban Apple Accessibility APIs):"
            ))
            .font(.system(size: 12))
            .foregroundColor(PasiyaTheme.textSecondary)
            
            // Secret Setting 1: Fast Touch Response
            Toggle(isOn: $fastTouchChecked) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("1. Fast Touch Response (0.10s Hold + Haptic Fast)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text(L10n.t(
                        lang,
                        si: "Settings ▸ Accessibility ▸ Touch ▸ Haptic Touch: Fast | Touch Accommodations: Hold 0.10s, Swipe Gestures 8X",
                        en: "Settings ▸ Accessibility ▸ Touch ▸ Haptic Touch: Fast | Touch Accommodations: Hold 0.10s, Swipe 8X"
                    ))
                    .font(.system(size: 11))
                    .foregroundColor(PasiyaTheme.cyberCyan)
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: PasiyaTheme.matrixGreen))
            
            Divider().background(Color.white.opacity(0.1))
            
            // Secret Setting 2: Gliding Cursor (iPhone True DPI Equivalent)
            Toggle(isOn: $glidingCursorChecked) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("2. Gliding Cursor Refined = Speed \(profile.iosGlidingCursorSpeed) (≈\(profile.equivalentAndroidDPI) DPI)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text(L10n.t(
                        lang,
                        si: "Settings ▸ Accessibility ▸ Switch Control (OFF තියෙද්දිම) ▸ Gliding Cursor: Refined ▸ Speed: \(profile.iosGlidingCursorSpeed)",
                        en: "Settings ▸ Accessibility ▸ Switch Control ▸ Gliding Cursor: Refined ▸ Speed: \(profile.iosGlidingCursorSpeed)"
                    ))
                    .font(.system(size: 11))
                    .foregroundColor(PasiyaTheme.gold)
                }
            }
            .toggleStyle(SwitchToggleStyle(tint: PasiyaTheme.matrixGreen))
            
            Button {
                Haptics.impact(.medium)
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    Image(systemName: "gearshape.2.fill")
                    Text(L10n.t(lang, si: "OPEN iOS SETTINGS NOW", en: "OPEN iOS SETTINGS NOW"))
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 11).fill(PasiyaTheme.gold))
            }
        }
        .esportsCard(borderColor: PasiyaTheme.crimson.opacity(0.45))
    }
}
