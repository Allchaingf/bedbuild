import SwiftUI
import Combine

// MARK: - Splash: raised-bed box fills with soil to the rim, the cubic gauge
// climbs, and timber boards slide in along both sides. One coordinator timer
// stages everything; all looping state resets on disappear.

struct LaunchView: View {
    let onFinish: () -> Void

    // One coordinator timer.
    @State private var phase: Int = 0
    @State private var elapsed: Double = 0
    @State private var timer: AnyCancellable?
    @State private var isVisible = true

    // Layer 1 — background gradient shift
    @State private var bgShift = false
    // Layer 2 — soil fill + cubic gauge + boards
    @State private var fill: CGFloat = 0
    @State private var cubic: Double = 0
    @State private var boardsIn = false
    // Layer 3 — logo entrance / exit
    @State private var logoIn = false
    @State private var exitImplode = false

    var body: some View {
        ZStack {
            // Layer 1: shifting blue-white wash
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(hex: "#F3F8FD"),
                    bgShift ? Color(hex: "#E7F0FB") : Color(hex: "#F3F8FD"),
                    Color(hex: "#DAE8F6")
                ]),
                startPoint: bgShift ? .topLeading : .top,
                endPoint: bgShift ? .bottomTrailing : .bottom)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true), value: bgShift)

            // Layer 2: the filling bed box + boards + gauge
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let boxW = w * 0.56
                let boxH = h * 0.20
                let cx = w * 0.5
                let cy = h * 0.42
                let leftX = cx - boxW / 2
                let rightX = cx + boxW / 2
                let topY = cy - boxH / 2
                let botY = cy + boxH / 2
                let soilTopY = botY - fill * (botY - topY)

                ZStack {
                    // boards sliding in from each side
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppGradient.timber)
                        .frame(width: boxW * 0.9, height: 14)
                        .position(x: cx, y: botY + 46)
                        .offset(x: boardsIn ? 0 : -w)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppGradient.timber)
                        .frame(width: boxW * 0.7, height: 12)
                        .position(x: cx, y: botY + 70)
                        .offset(x: boardsIn ? 0 : w)

                    // soil fill
                    Path { p in
                        p.move(to: CGPoint(x: leftX, y: soilTopY))
                        p.addLine(to: CGPoint(x: rightX, y: soilTopY))
                        p.addLine(to: CGPoint(x: rightX, y: botY))
                        p.addLine(to: CGPoint(x: leftX, y: botY))
                        p.closeSubpath()
                    }
                    .fill(AppGradient.soil)

                    // soil surface
                    Path { p in
                        p.move(to: CGPoint(x: leftX, y: soilTopY))
                        p.addLine(to: CGPoint(x: rightX, y: soilTopY))
                    }
                    .stroke(Color(hex: "#9A6B41"), lineWidth: 3)

                    // box frame (timber)
                    Path { p in
                        p.move(to: CGPoint(x: leftX, y: topY))
                        p.addLine(to: CGPoint(x: rightX, y: topY))
                        p.addLine(to: CGPoint(x: rightX, y: botY))
                        p.addLine(to: CGPoint(x: leftX, y: botY))
                        p.closeSubpath()
                    }
                    .stroke(Color(hex: "#C8862F"), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                    .shadow(color: AppColor.orangeGlow, radius: 8)

                    // cubic gauge (vertical bar climbing beside the box)
                    VStack(spacing: 6) {
                        Text(String(format: "%.2f m³", cubic))
                            .font(.system(size: 13, weight: .heavy, design: .monospaced))
                            .foregroundColor(Color(hex: "#E0650C"))
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Color(hex: "#DAE8F6")).frame(width: 12, height: boxH + 30)
                            Capsule().fill(AppGradient.volume).frame(width: 12, height: (boxH + 30) * fill)
                        }
                    }
                    .position(x: rightX + 40, y: cy)
                }
            }

            // Layer 3: logo + title + caption
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(AppColor.primary.opacity(0.16))
                        .frame(width: 104, height: 104)
                    Image(systemName: "square.stack.3d.up.fill")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundColor(AppColor.primary)
                        .shadow(color: AppColor.blueGlow, radius: 10)
                }
                Text("Bed Build")
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColor.textHeading)
                Text("Build the bed, fill it deep.")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(AppColor.textSecondary)
            }
            .scaleEffect(exitImplode ? 1.4 : (logoIn ? 1.0 : 0.6))
            .opacity(exitImplode ? 0 : (logoIn ? 1 : 0))
            .offset(y: 150)
        }
        .onAppear { startCoordinator() }
        .onDisappear { stopAll() }
    }

    private func startCoordinator() {
        isVisible = true
        bgShift = true
        let tick = 0.05
        timer = Timer.publish(every: tick, on: .main, in: .common)
            .autoconnect()
            .sink { _ in
                elapsed += tick
                advance()
            }
    }

    private func advance() {
        if elapsed >= 0.4 && phase < 1 {
            phase = 1
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) { boardsIn = true }
            // soil rises over ~1.2s
            withAnimation(.easeInOut(duration: 1.2)) { fill = 1.0 }
        }
        // cubic gauge value tracks the same window the soil rises (driven by the
        // coordinator timer — no nested async chains).
        if phase >= 1 {
            cubic = 0.84 * min(1.0, max(0, (elapsed - 0.4) / 1.2))
        }
        if elapsed >= 1.4 && phase < 2 {
            phase = 2
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { logoIn = true }
        }
        if elapsed >= 2.2 && phase < 3 {
            phase = 3
            withAnimation(.easeIn(duration: 0.34)) { exitImplode = true }
        }
        if elapsed >= 2.6 {
            stopAll()
            onFinish()
        }
    }

    private func stopAll() {
        timer?.cancel()
        timer = nil
        isVisible = false
        bgShift = false
    }
}
