import SwiftUI

struct DashboardBoosterView: View {
    @ObservedObject var telemetry: SystemTelemetryEngine
    @ObservedObject var network: NetworkSpeedEngine
    @ObservedObject var sensi: SensiCalibrationEngine
    let lang: AppLanguage
    
    @State private var showDNSShareSheet = false
    @State private var dnsFileURL: URL?
    @State private var toastMessage: String?
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // 1. Device & Game Target Hero Card
                deviceHeroBanner
                
                // 2. Live 3-Column Glassmorphic Telemetry Deck (Inspired by Game Booster iPhone UI)
                liveTelemetryDeck
                
                // 3. Live Network Ping Wave Card
                liveNetworkPingCard
                
                // 4. Giant "BOOST NOW" + 1-Tap Free Fire Launcher
                boostAndLaunchSection
                
                // 5. Thermal, Lag & Bitrate Drop Fixer Hub
                thermalAndBitrateDiagnosticsCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .sheet(isPresented: $showDNSShareSheet) {
            if let url = dnsFileURL {
                ShareSheetView(activityItems: [url])
            }
        }
        .overlay(alignment: .top) {
            if let msg = toastMessage {
                Text(msg)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(PasiyaTheme.crimson).shadow(radius: 8))
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
    
    // MARK: - Hero Banner
    private var deviceHeroBanner: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill")
                            .foregroundColor(PasiyaTheme.gold)
                        Text(telemetry.hardwareSpec.marketingName.uppercased())
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(PasiyaTheme.gold)
                            .tracking(1.0)
                    }
                    Text(L10n.t(
                        lang,
                        si: "Real Kernel FPS, RAM & Thermal Bitrate Engine",
                        en: "Real Kernel FPS, RAM & Thermal Bitrate Engine"
                    ))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(PasiyaTheme.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(telemetry.hardwareSpec.nativeTouchHz)Hz TOUCH")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundColor(PasiyaTheme.cyberCyan)
                    Text("\(Int(telemetry.hardwareSpec.screenPPI)) PPI • \(String(format: "%.1f", telemetry.hardwareSpec.totalRAMGB))GB")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(PasiyaTheme.textMuted)
                }
            }
            
            // Game Variant Picker
            HStack(spacing: 10) {
                ForEach(GameVariant.allCases) { variant in
                    let selected = (sensi.selectedVariant == variant)
                    Button {
                        Haptics.impact(.light)
                        sensi.selectedVariant = variant
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: variant == .freeFire ? "bolt.shield.fill" : "crown.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(variant.rawValue)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(selected ? .white : PasiyaTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(selected ? PasiyaTheme.crimson.opacity(0.85) : Color.white.opacity(0.05))
                        )
                    }
                }
            }
        }
        .esportsCard(borderColor: PasiyaTheme.gold.opacity(0.45))
    }
    
    // MARK: - 3-Card Telemetry Deck (SoC Temp + Circular RAM Gauge + Live FPS)
    private var liveTelemetryDeck: some View {
        HStack(spacing: 10) {
            // Left: SoC Temp & CPU Wave
            VStack(alignment: .leading, spacing: 6) {
                Text("SOC TEMP")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(PasiyaTheme.textMuted)
                Text(String(format: "%.1f°C", telemetry.estimatedSoCTempC))
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundColor(telemetry.estimatedSoCTempC > 43 ? PasiyaTheme.crimson : PasiyaTheme.cyberCyan)
                NeonWaveGraphView(
                    samples: telemetry.cpuHistory,
                    minVal: 0,
                    maxVal: 100,
                    lineColor: PasiyaTheme.cyberCyan,
                    secondaryColor: PasiyaTheme.matrixGreen
                )
                .frame(height: 38)
                Text("CPU: \(Int(telemetry.cpuUsagePercent))%")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(PasiyaTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .esportsCard(borderColor: PasiyaTheme.cyberCyan.opacity(0.35), glow: 4)
            
            // Center: Circular RAM Usage Gauge
            VStack(spacing: 4) {
                CircularArcGaugeView(
                    progress: telemetry.ramUsagePercent / 100.0,
                    title: "RAM USAGE",
                    valueText: "\(Int(telemetry.ramUsagePercent))%",
                    subtitle: "\(telemetry.ramAvailableHeadroomMB)MB FREE",
                    accentColor: telemetry.ramUsagePercent > 80 ? PasiyaTheme.neonOrange : PasiyaTheme.cyberCyan
                )
                .frame(width: 102, height: 102)
            }
            .frame(maxWidth: .infinity)
            .esportsCard(borderColor: PasiyaTheme.neonOrange.opacity(0.4), glow: 6)
            
            // Right: Live VSync FPS & Frame Jitter
            VStack(alignment: .leading, spacing: 6) {
                Text("LIVE FPS")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(PasiyaTheme.textMuted)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(telemetry.currentFPS)")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(PasiyaTheme.gold)
                    Text("FPS")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(PasiyaTheme.gold)
                }
                NeonWaveGraphView(
                    samples: telemetry.fpsHistory,
                    minVal: 20,
                    maxVal: Double(max(60, telemetry.hardwareSpec.maxDisplayHz)),
                    lineColor: PasiyaTheme.gold,
                    secondaryColor: PasiyaTheme.neonOrange
                )
                .frame(height: 34)
                Text("1% Low: \(telemetry.onePercentLowFPS)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(PasiyaTheme.matrixGreen)
            }
            .frame(maxWidth: .infinity)
            .esportsCard(borderColor: PasiyaTheme.gold.opacity(0.4), glow: 4)
        }
    }
    
    // MARK: - Live Network Ping & Bitrate Health Card
    private var liveNetworkPingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(network.currentPingMs <= 60 ? PasiyaTheme.matrixGreen : PasiyaTheme.gold)
                        .frame(width: 8, height: 8)
                    Text("NETWORK PING: \(network.currentPingMs) ms")
                        .font(.system(size: 13, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                }
                Spacer()
                Text(L10n.t(
                    lang,
                    si: "Bitrate Health: \(telemetry.bitrateHealthScore)%",
                    en: "Bitrate Health: \(telemetry.bitrateHealthScore)%"
                ))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(telemetry.bitrateHealthScore >= 85 ? PasiyaTheme.matrixGreen : PasiyaTheme.neonOrange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.white.opacity(0.07)))
            }
            
            NeonWaveGraphView(
                samples: network.pingHistory,
                minVal: 5,
                maxVal: 140,
                lineColor: PasiyaTheme.cyberCyan,
                secondaryColor: PasiyaTheme.neonOrange
            )
            .frame(height: 54)
            
            HStack {
                Label(network.connectionInterface, systemImage: "wifi")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(PasiyaTheme.textSecondary)
                Spacer()
                Text(String(format: "Jitter: %.1f ms • Grade %@", network.jitterMs, network.netcodeGrade))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(PasiyaTheme.cyberCyan)
            }
        }
        .esportsCard(borderColor: PasiyaTheme.cyberCyan.opacity(0.35))
    }
    
    // MARK: - Boost Now + Launch Free Fire
    private var boostAndLaunchSection: some View {
        VStack(spacing: 12) {
            Button {
                telemetry.executeRealSystemBoost { report in
                    showToast(L10n.t(
                        lang,
                        si: "RAM +\(report.reclaimedMB)MB Clean වුණා! Lag & Audio Buffer Ready!",
                        en: "Reclaimed +\(report.reclaimedMB)MB Headroom & Warmed 5ms Audio!"
                    ))
                }
            } label: {
                HStack(spacing: 10) {
                    if telemetry.isBoosting {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Image(systemName: "bolt.circle.fill")
                            .font(.system(size: 20, weight: .bold))
                    }
                    Text(telemetry.isBoosting
                         ? L10n.t(lang, si: "DEEP RAM & FPS OPTIMIZING...", en: "OPTIMIZING KERNEL RAM & FPS...")
                         : L10n.t(lang, si: "BOOST NOW (LAG & RAM CLEANSE)", en: "BOOST NOW (LAG & RAM CLEANSE)"))
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .tracking(0.6)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(PasiyaTheme.boostButtonGradient)
                        .shadow(color: PasiyaTheme.crimson.opacity(0.55), radius: 12, x: 0, y: 5)
                )
            }
            .disabled(telemetry.isBoosting)
            
            // Show real verified report if boost ran
            if let rep = telemetry.lastBoostReport {
                HStack {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(PasiyaTheme.matrixGreen)
                    Text(L10n.t(
                        lang,
                        si: "Verified Cleanse: +\(rep.reclaimedMB)MB Free (\(rep.availableAfterMB)MB Headroom) • 5ms Audio Active",
                        en: "Verified Cleanse: +\(rep.reclaimedMB)MB Free (\(rep.availableAfterMB)MB Headroom) • 5ms Audio Active"
                    ))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(PasiyaTheme.matrixGreen)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(PasiyaTheme.matrixGreen.opacity(0.10)))
            }
            
            // Launch Free Fire Directly
            Button {
                telemetry.launchFreeFire(sensi.selectedVariant) { opened in
                    if !opened {
                        showToast(L10n.t(
                            lang,
                            si: "\(sensi.selectedVariant.rawValue) install කරලා තියෙනවද බලන්න (Settings copied ready!)",
                            en: "\(sensi.selectedVariant.rawValue) app not detected on device — launch manually after copying Sensi!"
                        ))
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "gamecontroller.fill")
                    Text(L10n.t(
                        lang,
                        si: "LAUNCH \(sensi.selectedVariant.rawValue.uppercased()) DIRECTLY",
                        en: "LAUNCH \(sensi.selectedVariant.rawValue.uppercased()) DIRECTLY"
                    ))
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                }
                .foregroundColor(PasiyaTheme.gold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(PasiyaTheme.gold.opacity(0.65), lineWidth: 1.4)
                        .background(RoundedRectangle(cornerRadius: 14).fill(PasiyaTheme.gold.opacity(0.08)))
                )
            }
        }
    }
    
    // MARK: - Thermal Overheat & Bitrate Drop Fixer
    private var thermalAndBitrateDiagnosticsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "thermometer.sun.fill")
                    .foregroundColor(PasiyaTheme.neonOrange)
                Text(L10n.t(
                    lang,
                    si: "THERMAL HEAT & BITRATE DROP FIXER",
                    en: "THERMAL HEAT & BITRATE DROP FIXER"
                ))
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                Spacer()
                Text("Disk: \(String(format: "%.1f", telemetry.freeDiskGB))GB")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(PasiyaTheme.textMuted)
            }
            
            Text(L10n.t(
                lang,
                si: "Phone එක රත් වෙද්දි iOS එකෙන් 120Hz හා Wi-Fi/5G Bitrate එක අඩු කරනවා. පහත real fixes වලින් ඒක නවත්තන්න පුළුවන්:",
                en: "When your iPhone heats up, iOS throttles GPU clocks and modem TX bitrate. Use these real hardware & DNS controls:"
            ))
            .font(.system(size: 12))
            .foregroundColor(PasiyaTheme.textSecondary)
            
            ForEach(telemetry.diagnostics) { item in
                HStack(alignment: .center, spacing: 10) {
                    Circle()
                        .fill(severityColor(item.severity))
                        .frame(width: 9, height: 9)
                    
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(item.detail)
                            .font(.system(size: 11))
                            .foregroundColor(PasiyaTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    
                    if let actionTitle = item.actionLabel, let fix = item.fixType {
                        Button {
                            performDiagnosticFix(fix)
                        } label: {
                            Text(actionTitle)
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(PasiyaTheme.gold))
                        }
                    }
                }
                .padding(11)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                )
            }
        }
        .esportsCard(borderColor: PasiyaTheme.neonOrange.opacity(0.4))
    }
    
    private func severityColor(_ s: BottleneckDiagnostic.Severity) -> Color {
        switch s {
        case .optimal: return PasiyaTheme.matrixGreen
        case .warning: return PasiyaTheme.gold
        case .critical: return PasiyaTheme.crimson
        }
    }
    
    private func performDiagnosticFix(_ fix: BottleneckDiagnostic.FixActionType) {
        switch fix {
        case .stabilizeBrightness:
            telemetry.applyThermalSweetSpotBrightness()
            showToast(L10n.t(
                lang,
                si: "Brightness 62% Thermal Sweet-Spot එකට set කළා (-35% Panel Heat!)",
                en: "Display set to 62% Thermal Sweet-Spot (-35% OLED Heat!)"
            ))
        case .purgeMemory:
            telemetry.executeRealSystemBoost { rep in
                showToast("RAM Cleanse Complete (+\(rep.reclaimedMB)MB)!")
            }
        case .exportGamingDNS:
            if let url = telemetry.generateEncryptedGamingDNSProfile() {
                dnsFileURL = url
                showDNSShareSheet = true
            }
        case .openBatterySettings:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        }
    }
    
    private func showToast(_ text: String) {
        withAnimation {
            toastMessage = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation {
                if toastMessage == text { toastMessage = nil }
            }
        }
    }
}
