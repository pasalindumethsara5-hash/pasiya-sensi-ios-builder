import SwiftUI
import UIKit

// MARK: - Glowing Smooth Bezier Wave Graph (FPS / Ping / CPU Telemetry)
struct NeonWaveGraphView: View {
    let samples: [Double]
    let minVal: Double
    let maxVal: Double
    let lineColor: Color
    let secondaryColor: Color
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let safeSamples = samples.count >= 2 ? samples : [minVal, maxVal]
            let range = max(1.0, maxVal - minVal)
            
            ZStack {
                // Area Fill under wave
                Path { path in
                    for (idx, val) in safeSamples.enumerated() {
                        let x = w * CGFloat(idx) / CGFloat(max(1, safeSamples.count - 1))
                        let normalized = min(1.0, max(0.0, (val - minVal) / range))
                        let y = h * (1.0 - CGFloat(normalized) * 0.84 - 0.08)
                        if idx == 0 {
                            path.move(to: CGPoint(x: x, y: h))
                            path.addLine(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [lineColor.opacity(0.36), secondaryColor.opacity(0.08), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                
                // Crisp Neon Stroke
                Path { path in
                    for (idx, val) in safeSamples.enumerated() {
                        let x = w * CGFloat(idx) / CGFloat(max(1, safeSamples.count - 1))
                        let normalized = min(1.0, max(0.0, (val - minVal) / range))
                        let y = h * (1.0 - CGFloat(normalized) * 0.84 - 0.08)
                        if idx == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(
                    LinearGradient(colors: [secondaryColor, lineColor], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
                )
                .shadow(color: lineColor.opacity(0.65), radius: 5, x: 0, y: 0)
            }
        }
    }
}

// MARK: - Glowing Circular Esports Arc Gauge (RAM / Bitrate / Security)
struct CircularArcGaugeView: View {
    let progress: Double // 0.0 ... 1.0
    let title: String
    let valueText: String
    let subtitle: String
    let accentColor: Color
    
    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.15, to: 0.85)
                .stroke(Color.white.opacity(0.09), style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .rotationEffect(.degrees(90))
            
            Circle()
                .trim(from: 0.15, to: 0.15 + (0.70 * CGFloat(min(1.0, max(0.02, progress)))))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [PasiyaTheme.matrixGreen, PasiyaTheme.cyberCyan, accentColor]),
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 11, lineCap: .round)
                )
                .rotationEffect(.degrees(90))
                .shadow(color: accentColor.opacity(0.55), radius: 6, x: 0, y: 0)
                .animation(.easeOut(duration: 0.45), value: progress)
            
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(PasiyaTheme.textMuted)
                    .tracking(0.8)
                Text(valueText)
                    .font(.system(size: 23, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(accentColor)
            }
        }
    }
}

// MARK: - Native UIKit Share / Profile Export Sheet (.mobileconfig & Presets)
struct ShareSheetView: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
