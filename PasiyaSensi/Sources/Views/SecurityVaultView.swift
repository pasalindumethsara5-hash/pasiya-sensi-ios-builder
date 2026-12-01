import SwiftUI

struct SecurityVaultView: View {
    @ObservedObject var security: SecurityShield
    @ObservedObject var sensi: SensiCalibrationEngine
    let lang: AppLanguage
    
    @State private var customPresetName: String = ""
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // 1. Security Score Hero Gauge
                HStack(spacing: 16) {
                    CircularArcGaugeView(
                        progress: Double(security.securityScore) / 100.0,
                        title: "SHIELD",
                        valueText: "\(security.securityScore)%",
                        subtitle: "AES-256-GCM",
                        accentColor: PasiyaTheme.matrixGreen
                    )
                    .frame(width: 108, height: 108)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundColor(PasiyaTheme.matrixGreen)
                            Text("MILITARY-GRADE SHIELD")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundColor(PasiyaTheme.matrixGreen)
                        }
                        Text(L10n.t(
                            lang,
                            si: "Secure Enclave Keychain + Anti-Hook + 0% Free Fire Ban Risk",
                            en: "Secure Enclave Keychain + Anti-Hook + 0% Free Fire Ban Risk"
                        ))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        
                        Button {
                            Haptics.impact(.medium)
                            security.runFullSecurityAudit()
                        } label: {
                            Label(L10n.t(lang, si: "Re-Scan Integrity", en: "Re-Scan Integrity"), systemImage: "arrow.clockwise.circle.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(PasiyaTheme.gold))
                        }
                    }
                    Spacer(minLength: 0)
                }
                .esportsCard(borderColor: PasiyaTheme.matrixGreen.opacity(0.5))
                
                // 2. Biometric Face ID / Passcode Vault Control
                VStack(alignment: .leading, spacing: 10) {
                    Toggle(isOn: Binding(
                        get: { security.biometricLockEnabled },
                        set: { newValue in
                            if newValue {
                                security.authenticateVault(reason: "Enable Face ID / Passcode Protection for PASIYA SENSI") { ok in
                                    if ok { security.biometricLockEnabled = true }
                                }
                            } else {
                                security.biometricLockEnabled = false
                            }
                        }
                    )) {
                        HStack(spacing: 10) {
                            Image(systemName: "faceid")
                                .font(.system(size: 22))
                                .foregroundColor(PasiyaTheme.cyberCyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.t(lang, si: "Face ID / Passcode Vault Lock", en: "Face ID / Passcode Vault Lock"))
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                Text(L10n.t(
                                    lang,
                                    si: "ඔයාගේ secret PASIYA SENSI presets වෙන කාටවත් බලන්න බැරි වෙන්න Lock කරන්න",
                                    en: "Protect your custom sensitivity vault with Apple Secure Enclave biometrics"
                                ))
                                .font(.system(size: 11))
                                .foregroundColor(PasiyaTheme.textSecondary)
                            }
                        }
                    }
                    .toggleStyle(SwitchToggleStyle(tint: PasiyaTheme.matrixGreen))
                    
                    if security.biometricLockEnabled {
                        Button {
                            security.lockVaultNow()
                        } label: {
                            Label("Lock App Immediate", systemImage: "lock.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(PasiyaTheme.gold)
                        }
                    }
                }
                .esportsCard(borderColor: PasiyaTheme.cyberCyan.opacity(0.4))
                
                // 3. Save Current Profile into Encrypted AES-256 Vault
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.t(lang, si: "AES-256 ENCRYPTED PRESET VAULT", en: "AES-256 ENCRYPTED PRESET VAULT"))
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(PasiyaTheme.gold)
                    
                    HStack(spacing: 8) {
                        TextField("Preset Name (e.g. Tournament M1887)", text: $customPresetName)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.07)))
                        
                        Button {
                            let clean = customPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
                            var copy = sensi.currentActiveProfile
                            copy.id = UUID()
                            copy.name = clean.isEmpty ? "Vault Pro #\(sensi.vaultCustomPresets.count + 1)" : clean
                            sensi.saveProfileToEncryptedVault(copy)
                            customPresetName = ""
                            Haptics.notify(.success)
                        } label: {
                            Text("Encrypt & Save")
                                .font(.system(size: 12, weight: .black))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 10).fill(PasiyaTheme.crimson))
                        }
                    }
                    
                    if sensi.vaultCustomPresets.isEmpty {
                        Text(L10n.t(
                            lang,
                            si: "තවම Custom Encrypted Presets නෑ — උඩින් නමක් දීලා Save කරන්න හෝ AIM & TOUCH වලින් Calibrate කරන්න.",
                            en: "No encrypted custom presets yet — save one above or run the Thumb AI Calibrator."
                        ))
                        .font(.system(size: 11))
                        .foregroundColor(PasiyaTheme.textMuted)
                    } else {
                        ForEach(sensi.vaultCustomPresets) { item in
                            HStack {
                                Image(systemName: "lock.doc.fill")
                                    .foregroundColor(PasiyaTheme.matrixGreen)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                    Text("Gen: \(item.general200) • RedDot: \(item.redDot200) • Fire: \(item.fireButtonSizePercent)%")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(PasiyaTheme.textSecondary)
                                }
                                Spacer()
                                Button {
                                    sensi.deleteVaultProfile(item)
                                } label: {
                                    Image(systemName: "trash.fill")
                                        .font(.system(size: 13))
                                        .foregroundColor(PasiyaTheme.crimson)
                                }
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04)))
                        }
                    }
                }
                .esportsCard(borderColor: PasiyaTheme.gold.opacity(0.35))
                
                // 4. Live 5-Layer Security Audit Breakdown
                VStack(alignment: .leading, spacing: 10) {
                    Text("LIVE RUNTIME INTEGRITY & ANTI-BAN CHECKS")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    
                    ForEach(security.auditChecks) { check in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: check.icon)
                                .foregroundColor(check.passed ? PasiyaTheme.matrixGreen : PasiyaTheme.crimson)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(check.title)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                Text(check.detail)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(PasiyaTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            Image(systemName: check.passed ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundColor(check.passed ? PasiyaTheme.matrixGreen : PasiyaTheme.crimson)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Color.white.opacity(0.04)))
                    }
                }
                .esportsCard(borderColor: PasiyaTheme.matrixGreen.opacity(0.35))
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
    }
}
