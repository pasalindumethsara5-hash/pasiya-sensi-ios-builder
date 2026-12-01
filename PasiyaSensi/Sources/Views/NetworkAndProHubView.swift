import SwiftUI

struct NetworkAndProHubView: View {
    @ObservedObject var network: NetworkSpeedEngine
    @ObservedObject var sensi: SensiCalibrationEngine
    let lang: AppLanguage
    
    @State private var selectedHUD: ClawHUDType = .threeFinger
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // 1. Real Speed, Ping, Jitter & Sustained Bitrate Tester
                speedAndBitrateCard
                
                // 2. Interactive 2 / 3 / 4-Finger Claw HUD Studio
                clawHUDBlueprintCard
                
                // 3. Weapon-Specific Recoil & Drag Matrix
                weaponRecoilMatrixCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
    }
    
    // MARK: - 1. Real Gaming Speed & Bitrate Stability Card
    private var speedAndBitrateCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "speedometer")
                    .foregroundColor(PasiyaTheme.cyberCyan)
                Text(L10n.t(
                    lang,
                    si: "GAMING SPEED, PING & BITRATE TEST",
                    en: "GAMING SPEED, PING & BITRATE TEST"
                ))
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                Spacer()
                Text("GRADE \(network.netcodeGrade)")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(.black)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(PasiyaTheme.matrixGreen))
            }
            
            // Server Region Selector
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(GamingServerRegion.allCases) { region in
                        let sel = (network.selectedRegion == region)
                        Button {
                            Haptics.impact(.light)
                            network.selectedRegion = region
                        } label: {
                            Text(region.rawValue)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(sel ? .white : PasiyaTheme.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule().fill(sel ? PasiyaTheme.cyberCyan.opacity(0.35) : Color.white.opacity(0.05))
                                )
                        }
                    }
                }
            }
            
            // 4-Metric Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                netMetricTile(label: "LIVE PING", value: "\(network.currentPingMs) ms", sub: "Best: \(network.minPingMs) ms", color: PasiyaTheme.matrixGreen)
                netMetricTile(label: "PACKET JITTER", value: String(format: "%.1f ms", network.jitterMs), sub: "Loss: \(String(format: "%.1f%%", network.packetLossPercent))", color: PasiyaTheme.cyberCyan)
                netMetricTile(label: "DOWNLOAD SPEED", value: network.downloadMbps > 0 ? String(format: "%.1f Mbps", network.downloadMbps) : "-- Mbps", sub: network.connectionInterface, color: PasiyaTheme.gold)
                netMetricTile(label: "GAMING BITRATE", value: network.sustainedBitrateKbps > 0 ? "\(network.sustainedBitrateKbps) Kbps" : "Ready", sub: "Stability: \(network.bitrateStabilityPercent)%", color: PasiyaTheme.neonOrange)
            }
            
            Button {
                network.runFullGamingSpeedTest()
            } label: {
                HStack(spacing: 8) {
                    if network.isRunningSpeedTest {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .black))
                    } else {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                    }
                    Text(network.isRunningSpeedTest
                         ? L10n.t(lang, si: "TESTING SPEED & BUFFERBLOAT...", en: "TESTING SPEED & BITRATE STABILITY...")
                         : L10n.t(lang, si: "START REAL SPEED & BITRATE TEST", en: "START REAL SPEED & BITRATE TEST"))
                        .font(.system(size: 13, weight: .black, design: .rounded))
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(LinearGradient(colors: [PasiyaTheme.cyberCyan, PasiyaTheme.matrixGreen], startPoint: .leading, endPoint: .trailing))
                )
            }
            .disabled(network.isRunningSpeedTest)
        }
        .esportsCard(borderColor: PasiyaTheme.cyberCyan.opacity(0.45))
    }
    
    // MARK: - 2. Interactive Claw HUD Layout Blueprint
    private var clawHUDBlueprintCard: some View {
        let firePct = sensi.currentActiveProfile.fireButtonSizePercent
        let nodes = SensiCalibrationEngine.hudNodes(for: selectedHUD, fireSize: firePct)
        
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "square.grid.3x3.topleft.filled")
                    .foregroundColor(PasiyaTheme.gold)
                Text(L10n.t(lang, si: "PRO CLAW HUD BLUEPRINT", en: "PRO CLAW HUD BLUEPRINT"))
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
            }
            
            HStack(spacing: 6) {
                ForEach(ClawHUDType.allCases) { hud in
                    let active = (selectedHUD == hud)
                    Button {
                        Haptics.impact(.light)
                        selectedHUD = hud
                    } label: {
                        Text(hud.rawValue.replacingOccurrences(of: " Pro One-Tap", with: "").replacingOccurrences(of: " Fast Gloo", with: "").replacingOccurrences(of: " Esports Claw", with: ""))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(active ? .white : PasiyaTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 9).fill(active ? PasiyaTheme.crimson : Color.white.opacity(0.06)))
                    }
                }
            }
            
            // Landscape Phone HUD Map
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    // Crosshair center
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.35))
                        .position(x: w * 0.5, y: h * 0.5)
                    
                    ForEach(nodes) { node in
                        let diameter = max(28, min(52, CGFloat(node.sizePercent) * 0.62))
                        VStack(spacing: 1) {
                            ZStack {
                                Circle()
                                    .fill(node.colorHex.opacity(0.26))
                                    .frame(width: diameter, height: diameter)
                                Circle()
                                    .stroke(node.colorHex, lineWidth: 1.8)
                                    .frame(width: diameter, height: diameter)
                                Text("\(node.sizePercent)%")
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            Text(node.shortCode)
                                .font(.system(size: 8, weight: .heavy, design: .rounded))
                                .foregroundColor(node.colorHex)
                        }
                        .position(x: w * node.xPercent, y: h * node.yPercent)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.black.opacity(0.55))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.14), lineWidth: 1.2))
                )
            }
            .frame(height: 195)
        }
        .esportsCard(borderColor: PasiyaTheme.gold.opacity(0.4))
    }
    
    // MARK: - 3. Weapon-Specific Drag & Recoil Guide
    private var weaponRecoilMatrixCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "burst.fill")
                    .foregroundColor(PasiyaTheme.crimson)
                Text(L10n.t(
                    lang,
                    si: "WEAPON RECOIL & ONE-TAP DRAG GUIDE",
                    en: "WEAPON RECOIL & ONE-TAP DRAG GUIDE"
                ))
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundColor(.white)
                Spacer()
            }
            
            ForEach(SensiCalibrationEngine.weaponSpecs) { spec in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(spec.weaponName)
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(PasiyaTheme.gold)
                        Spacer()
                        Text("Fire Btn: \(spec.optimalFireButton)%")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(PasiyaTheme.matrixGreen)
                    }
                    Text("Pattern: \(spec.dragPattern)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(PasiyaTheme.cyberCyan)
                    Text(lang == .sinhala ? spec.tipSinhala : spec.tipEnglish)
                        .font(.system(size: 11))
                        .foregroundColor(PasiyaTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.04)))
            }
        }
        .esportsCard(borderColor: PasiyaTheme.crimson.opacity(0.38))
    }
    
    private func netMetricTile(label: String, value: String, sub: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(PasiyaTheme.textMuted)
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(sub)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(PasiyaTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 13).fill(Color.white.opacity(0.04)))
    }
}
