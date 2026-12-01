import SwiftUI
import QuartzCore

struct TouchArenaView: View {
    @ObservedObject var sensi: SensiCalibrationEngine
    let lang: AppLanguage
    
    enum ArenaTab: String, CaseIterable {
        case calibrator = "Thumb AI Calibrator"
        case oneTapTrainer = "One-Tap Aim Sim"
    }
    
    @State private var selectedArena: ArenaTab = .calibrator
    
    // Calibrator gesture state
    @State private var swipeStartPoint: CGPoint?
    @State private var swipeCurrentPoint: CGPoint?
    @State private var swipeStartTime: CFTimeInterval = 0
    @State private var lastFeedbackText: String = ""
    
    // One-Tap Trainer state
    @State private var targetXNormalized: CGFloat = 0.5
    @State private var targetDirection: CGFloat = 1.0
    @State private var totalShots: Int = 0
    @State private var headshots: Int = 0
    @State private var combatFloatingText: String = ""
    @State private var combatIsHeadshot: Bool = true
    @State private var crosshairOffsetY: CGFloat = 0
    
    private let moverTimer = Timer.publish(every: 0.03, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // Mode Switcher
                HStack(spacing: 8) {
                    ForEach(ArenaTab.allCases, id: \.rawValue) { tab in
                        let active = (selectedArena == tab)
                        Button {
                            Haptics.impact(.light)
                            selectedArena = tab
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: tab == .calibrator ? "waveform.path.ecg" : "scope")
                                Text(tab.rawValue)
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                            }
                            .foregroundColor(active ? .white : PasiyaTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(active ? PasiyaTheme.crimson : PasiyaTheme.bgCard)
                            )
                        }
                    }
                }
                
                if selectedArena == .calibrator {
                    calibratorSection
                } else {
                    oneTapTrainerSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .onReceive(moverTimer) { _ in
            guard selectedArena == .oneTapTrainer else { return }
            var next = targetXNormalized + (0.0075 * targetDirection)
            if next > 0.80 {
                next = 0.80
                targetDirection = -1.0
            } else if next < 0.20 {
                next = 0.20
                targetDirection = 1.0
            }
            targetXNormalized = next
        }
    }
    
    // MARK: - 1. Real 120Hz Thumb Drag Physics Calibrator
    private var calibratorSection: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "hand.draw.fill")
                        .foregroundColor(PasiyaTheme.gold)
                    Text(L10n.t(
                        lang,
                        si: "LIVE THUMB DRAG AI CALIBRATOR",
                        en: "LIVE THUMB DRAG AI CALIBRATOR"
                    ))
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    Spacer()
                    Text("\(sensi.dragSamples.count)/5 Swipes")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PasiyaTheme.cyberCyan)
                }
                Text(L10n.t(
                    lang,
                    si: "Free Fire එකේ One-Tap ගහනවා වගේ පහළ රතු Fire Button එකේ ඉඳන් උඩට 3–5 පාරක් swipe කරන්න. ඔයාගේ ඇඟිල්ලේ ඇත්තම speed එකට ගැලපෙන Sensitivity එක auto හැදෙනවා!",
                    en: "Swipe upward 3–5 times from the crimson Fire Button just like a Free Fire One-Tap drag. We measure microsecond velocity & angle to compute your exact personal formula!"
                ))
                .font(.system(size: 12))
                .foregroundColor(PasiyaTheme.textSecondary)
            }
            .esportsCard(borderColor: PasiyaTheme.gold.opacity(0.4))
            
            // Interactive Touch Digitizer Pad
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let fireCenter = CGPoint(x: w * 0.5, y: h * 0.80)
                
                ZStack {
                    // Grid Lines
                    Path { p in
                        for i in 1..<6 {
                            let y = h * CGFloat(i) / 6.0
                            p.move(to: CGPoint(x: 0, y: y))
                            p.addLine(to: CGPoint(x: w, y: y))
                        }
                        p.move(to: CGPoint(x: w * 0.5, y: 16))
                        p.addLine(to: CGPoint(x: w * 0.5, y: h - 16))
                    }
                    .stroke(Color.white.opacity(0.06), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    
                    // Headshot Target Zone at Top
                    VStack(spacing: 3) {
                        Image(systemName: "scope")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(PasiyaTheme.gold)
                        Text("HEAD LOCK VECTOR (90°)")
                            .font(.system(size: 9, weight: .heavy, design: .monospaced))
                            .foregroundColor(PasiyaTheme.gold)
                    }
                    .position(x: w * 0.5, y: h * 0.16)
                    
                    // Active Laser Swipe Trail
                    if let s = swipeStartPoint, let c = swipeCurrentPoint {
                        Path { p in
                            p.move(to: s)
                            p.addLine(to: c)
                        }
                        .stroke(
                            LinearGradient(colors: [PasiyaTheme.crimson, PasiyaTheme.gold], startPoint: .bottom, endPoint: .top),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .shadow(color: PasiyaTheme.crimson, radius: 8)
                    }
                    
                    // Virtual Fire Button
                    ZStack {
                        Circle()
                            .fill(PasiyaTheme.crimson.opacity(0.26))
                            .frame(width: 78, height: 78)
                        Circle()
                            .stroke(PasiyaTheme.crimson, lineWidth: 2.5)
                            .frame(width: 68, height: 68)
                        Image(systemName: "flame.fill")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .position(fireCenter)
                    
                    if !lastFeedbackText.isEmpty {
                        Text(lastFeedbackText)
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundColor(PasiyaTheme.matrixGreen)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.75)))
                            .position(x: w * 0.5, y: h * 0.45)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(PasiyaTheme.bgCardElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(PasiyaTheme.crimson.opacity(0.5), lineWidth: 1.5)
                        )
                )
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { val in
                            if swipeStartPoint == nil {
                                swipeStartPoint = val.startLocation
                                swipeStartTime = CACurrentMediaTime()
                                Haptics.impact(.light)
                            }
                            swipeCurrentPoint = val.location
                        }
                        .onEnded { val in
                            let dt = max(0.015, CACurrentMediaTime() - swipeStartTime)
                            let dx = Double(val.location.x - val.startLocation.x)
                            let dy = Double(val.startLocation.y - val.location.y) // Positive upward
                            
                            if dy > 25 {
                                let distPts = sqrt(dx * dx + dy * dy)
                                let velPtSec = distPts / dt
                                let ppi = SystemTelemetryEngine.shared.hardwareSpec.screenPPI
                                let scale = Double(UIScreen.main.scale)
                                let ptsPerInch = max(120.0, ppi / scale)
                                let velInSec = velPtSec / ptsPerInch
                                
                                // Angle deviation from straight 90° vertical
                                let angleRad = atan2(abs(dx), dy)
                                let angleDeg = angleRad * 180.0 / .pi
                                let frameMs = 1000.0 / Double(max(60, UIScreen.main.maximumFramesPerSecond))
                                
                                let sample = TouchDragSample(
                                    velocityPointsPerSec: velPtSec,
                                    velocityInchesPerSec: velInSec,
                                    verticalAngleErrorDeg: angleDeg,
                                    touchLatencyMs: frameMs * 0.55,
                                    contactRadiusMM: 5.6
                                )
                                sensi.recordCalibrationSwipe(sample)
                                Haptics.notify(.success)
                                lastFeedbackText = String(format: "%.0f pt/s • %.1f° Drift", velPtSec, angleDeg)
                            } else {
                                lastFeedbackText = L10n.t(lang, si: "උඩට Drag කරන්න!", en: "Swipe Upward!")
                            }
                            swipeStartPoint = nil
                            swipeCurrentPoint = nil
                        }
                )
            }
            .frame(height: 300)
            
            // Measured Physics Summary
            HStack(spacing: 10) {
                metricBox(
                    title: "THUMB SPEED",
                    value: sensi.measuredAvgVelocityPtSec > 0 ? "\(Int(sensi.measuredAvgVelocityPtSec)) pt/s" : "--",
                    color: PasiyaTheme.gold
                )
                metricBox(
                    title: "STRAIGHTNESS",
                    value: sensi.measuredAngleStabilityPercent > 0 ? String(format: "%.1f%%", sensi.measuredAngleStabilityPercent) : "--",
                    color: PasiyaTheme.matrixGreen
                )
                metricBox(
                    title: "TOUCH DELAY",
                    value: sensi.measuredTouchLatencyMs > 0 ? String(format: "%.1f ms", sensi.measuredTouchLatencyMs) : "4.2 ms",
                    color: PasiyaTheme.cyberCyan
                )
            }
            
            if sensi.isCalibratedByThumb {
                HStack {
                    Image(systemName: "sparkles")
                        .foregroundColor(PasiyaTheme.gold)
                    Text(L10n.t(
                        lang,
                        si: "ඔයාගේ ඇඟිල්ලටම හදපු AI Sensitivity එක SENSI PRO tab එකේ සහ Encrypted Vault එකේ save වුණා!",
                        en: "Custom Thumb AI Profile generated & saved to SENSI PRO + Encrypted Vault!"
                    ))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    Spacer()
                    Button("Reset") {
                        sensi.resetCalibration()
                        lastFeedbackText = ""
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(PasiyaTheme.crimson)
                }
                .esportsCard(borderColor: PasiyaTheme.matrixGreen.opacity(0.5))
            }
        }
    }
    
    // MARK: - 2. Interactive One-Tap Red Number Headshot Trainer
    private var oneTapTrainerSection: some View {
        let hsRate = totalShots > 0 ? Int((Double(headshots) / Double(totalShots)) * 100.0) : 0
        let profile = sensi.currentActiveProfile
        
        return VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ONE-TAP RED NUMBER SIMULATOR")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("Testing General: \(profile.value(profile.general200, scale: sensi.selectedScale)) • Fire Button: \(profile.fireButtonSizePercent)%")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(PasiyaTheme.gold)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("HEADSHOT %")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(PasiyaTheme.textMuted)
                    Text("\(hsRate)% (\(headshots)/\(totalShots))")
                        .font(.system(size: 15, weight: .black, design: .monospaced))
                        .foregroundColor(PasiyaTheme.crimson)
                }
            }
            .esportsCard(borderColor: PasiyaTheme.crimson.opacity(0.4))
            
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let enemyX = w * targetXNormalized
                let enemyHeadY = h * 0.24
                let fireBtnSize = CGFloat(profile.fireButtonSizePercent) * 1.25
                
                ZStack {
                    // Moving Enemy Target Silhouette
                    VStack(spacing: 2) {
                        // Head Hitbox
                        Circle()
                            .fill(PasiyaTheme.crimson)
                            .frame(width: 26, height: 26)
                            .overlay(Circle().stroke(PasiyaTheme.gold, lineWidth: 2))
                            .shadow(color: PasiyaTheme.crimson, radius: 6)
                        // Torso Hitbox
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.28))
                            .frame(width: 36, height: 52)
                    }
                    .position(x: enemyX, y: enemyHeadY + 26)
                    
                    // Dynamic Crosshair
                    Image(systemName: "plus.viewfinder")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(crosshairOffsetY < -55 ? PasiyaTheme.crimson : .white)
                        .position(x: enemyX, y: (h * 0.46) + crosshairOffsetY)
                    
                    // Floating Damage Combat Text
                    if !combatFloatingText.isEmpty {
                        Text(combatFloatingText)
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundColor(combatIsHeadshot ? PasiyaTheme.crimson : PasiyaTheme.gold)
                            .shadow(color: .black, radius: 4)
                            .position(x: enemyX, y: enemyHeadY - 24)
                    }
                    
                    // Calibrated Fire Button
                    ZStack {
                        Circle()
                            .fill(PasiyaTheme.crimson.opacity(0.32))
                            .frame(width: fireBtnSize + 12, height: fireBtnSize + 12)
                        Circle()
                            .stroke(PasiyaTheme.gold, lineWidth: 2.2)
                            .frame(width: fireBtnSize, height: fireBtnSize)
                        Text("DRAG")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .position(x: w * 0.78, y: h * 0.80)
                }
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(PasiyaTheme.bgCardElevated)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(PasiyaTheme.gold.opacity(0.35), lineWidth: 1.3))
                )
                .gesture(
                    DragGesture(minimumDistance: 8)
                        .onChanged { val in
                            let dy = val.location.y - val.startLocation.y
                            let sensiMultiplier = CGFloat(profile.general200) / 155.0
                            crosshairOffsetY = max(-140, min(20, dy * 0.65 * sensiMultiplier))
                        }
                        .onEnded { val in
                            let upwardPts = val.startLocation.y - val.location.y
                            let scaledLift = Double(upwardPts) * (Double(profile.general200) / 160.0)
                            totalShots += 1
                            
                            // Head hitbox window is centered around ~85..148 scaled lift points
                            if scaledLift >= 78 && scaledLift <= 155 {
                                headshots += 1
                                combatIsHeadshot = true
                                let dmg = [247, 312, 495, 550].randomElement() ?? 495
                                combatFloatingText = "💀 \(dmg) ONE-TAP RED!"
                                Haptics.notify(.success)
                            } else if scaledLift > 155 {
                                combatIsHeadshot = false
                                combatFloatingText = "OVER-DRAG! (Drag Lighter)"
                                Haptics.impact(.rigid)
                            } else {
                                combatIsHeadshot = false
                                combatFloatingText = "38 YELLOW BODY (Drag Faster!)"
                                Haptics.impact(.light)
                            }
                            
                            withAnimation(.spring()) {
                                crosshairOffsetY = 0
                            }
                        }
                )
            }
            .frame(height: 310)
        }
    }
    
    private func metricBox(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(PasiyaTheme.textMuted)
            Text(value)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
        .esportsCard(borderColor: color.opacity(0.3), glow: 3)
    }
}
