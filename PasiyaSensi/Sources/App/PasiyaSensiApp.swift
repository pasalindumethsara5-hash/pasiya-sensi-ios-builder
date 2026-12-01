import SwiftUI

@main
struct PasiyaSensiApp: App {
    @StateObject private var security = SecurityShield.shared
    @StateObject private var telemetry = SystemTelemetryEngine.shared
    @StateObject private var sensi = SensiCalibrationEngine.shared
    @StateObject private var network = NetworkSpeedEngine.shared
    
    @AppStorage("ps_app_language") private var languageRaw: String = AppLanguage.sinhala.rawValue
    @State private var selectedTab: Int = 0
    
    private var currentLang: AppLanguage {
        AppLanguage(rawValue: languageRaw) ?? .sinhala
    }
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                PasiyaTheme.bgPrimary.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Top Cyberpunk Brand Header
                    topBrandHeader
                    
                    // Main Active Module View
                    Group {
                        switch selectedTab {
                        case 0:
                            DashboardBoosterView(telemetry: telemetry, network: network, sensi: sensi, lang: currentLang)
                        case 1:
                            SensiLabView(sensi: sensi, lang: currentLang)
                        case 2:
                            TouchArenaView(sensi: sensi, lang: currentLang)
                        case 3:
                            NetworkAndProHubView(network: network, sensi: sensi, lang: currentLang)
                        default:
                            SecurityVaultView(security: security, sensi: sensi, lang: currentLang)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    // Custom 5-Tab Esports Navigation Dock
                    bottomEsportsDock
                }
                
                // Biometric Secure Enclave Curtain when Vault Lock is active
                if security.isVaultLocked {
                    biometricLockCurtain
                }
            }
            .preferredColorScheme(.dark)
        }
    }
    
    // MARK: - Top Brand Bar
    private var topBrandHeader: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(PasiyaTheme.boostButtonGradient)
                    .frame(width: 36, height: 36)
                Text("PS")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text("PASIYA SENSI")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .tracking(0.8)
                    Text("PRO")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(PasiyaTheme.gold))
                }
                Text("100% Native iOS • Zero-Ban Shield")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(PasiyaTheme.matrixGreen)
            }
            
            Spacer()
            
            // Instant Sinhala / English Toggle Pill
            Button {
                Haptics.impact(.light)
                languageRaw = (currentLang == .sinhala) ? AppLanguage.english.rawValue : AppLanguage.sinhala.rawValue
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "globe")
                        .font(.system(size: 11, weight: .bold))
                    Text(currentLang == .sinhala ? "සිංහල" : "EN")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                }
                .foregroundColor(PasiyaTheme.gold)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(Capsule().stroke(PasiyaTheme.gold.opacity(0.45), lineWidth: 1))
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(PasiyaTheme.bgPrimary.opacity(0.96))
    }
    
    // MARK: - Bottom 5-Tab Esports Dock
    private var bottomEsportsDock: some View {
        let tabs: [(Int, String, String)] = [
            (0, "bolt.shield.fill", "BOOST"),
            (1, "scope", "SENSI"),
            (2, "hand.draw.fill", "AIM PAD"),
            (3, "speedometer", "NET/HUD"),
            (4, "lock.shield.fill", "VAULT")
        ]
        
        return HStack(spacing: 0) {
            ForEach(tabs, id: \.0) { item in
                let active = (selectedTab == item.0)
                Button {
                    Haptics.impact(.light)
                    selectedTab = item.0
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.1)
                            .font(.system(size: active ? 18 : 16, weight: .bold))
                            .foregroundColor(active ? PasiyaTheme.crimson : PasiyaTheme.textMuted)
                        Text(item.2)
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .foregroundColor(active ? .white : PasiyaTheme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(active ? PasiyaTheme.crimson.opacity(0.18) : Color.clear)
                            .padding(.horizontal, 4)
                    )
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 8)
        .background(
            PasiyaTheme.bgCard
                .overlay(Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
    
    // MARK: - Face ID / Passcode Lock Curtain
    private var biometricLockCurtain: some View {
        ZStack {
            PasiyaTheme.bgPrimary.opacity(0.98).ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 58))
                    .foregroundColor(PasiyaTheme.crimson)
                    .shadow(color: PasiyaTheme.crimson.opacity(0.6), radius: 14)
                
                Text("PASIYA SENSI VAULT LOCKED")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Protected by AES-256-GCM & Secure Enclave Biometrics")
                    .font(.system(size: 13))
                    .foregroundColor(PasiyaTheme.textSecondary)
                
                Button {
                    security.authenticateVault { _ in }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "faceid")
                        Text("UNLOCK WITH FACE ID / PASSCODE")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(PasiyaTheme.boostButtonGradient))
                }
            }
            .padding(28)
        }
    }
}
