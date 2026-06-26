import SwiftUI

enum StartMode: String, CaseIterable, Identifiable {
    case createNow, useSample, startEmpty
    var id: String { rawValue }
    var label: String {
        switch self {
        case .createNow: return "Create Now"
        case .useSample: return "Use Sample"
        case .startEmpty: return "Start Empty"
        }
    }
    var icon: String {
        switch self {
        case .createNow: return "plus.square.fill"
        case .useSample: return "wand.and.stars"
        case .startEmpty: return "square.dashed"
        }
    }
    var detail: String {
        switch self {
        case .createNow: return "Build your first bed from the size you just set."
        case .useSample: return "Load a sample garden of beds, paths, soil and membrane."
        case .startEmpty: return "Open an empty project and add beds when ready."
        }
    }
}

struct OnboardingView: View {
    @EnvironmentObject var data: AppData
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var page = 0

    // selections that configure the app
    @State private var material: BedMaterial = .timberBoards
    @State private var length: Double = 200
    @State private var width: Double = 100
    @State private var height: Double = 40
    @State private var count: Int = 1
    @State private var fillDepth: Double = 35
    @State private var soilMix: SoilMix = .compostMix
    @State private var title: String = "My First Bed"
    @State private var priority: Priority = .normal
    @State private var startMode: StartMode = .createNow

    var body: some View {
        ZStack {
            AppGradient.splash.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColor.textSecondary)
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                }

                TabView(selection: $page) {
                    O1Material(material: $material).tag(0)
                    O2Size(length: $length, width: $width, height: $height, count: $count, material: material).tag(1)
                    O3SoilFill(length: length, width: width, height: height, count: count,
                               fillDepth: $fillDepth, soilMix: $soilMix, material: material).tag(2)
                    O4Record(title: $title, priority: $priority, startMode: $startMode).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Circle()
                            .fill(i == page ? AppColor.primary : AppColor.border)
                            .frame(width: i == page ? 10 : 7, height: i == page ? 10 : 7)
                            .animation(.spring(response: 0.3), value: page)
                    }
                }
                .padding(.vertical, 14)

                AppButton(title: buttonLabel, kind: page == 3 ? .action : .primary, action: next)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
            }
        }
    }

    private var buttonLabel: String {
        switch page {
        case 0: return "Enter \(material.label)"
        case 1: return "Set Bed Size"
        case 2: return "Set Soil Fill"
        default: return "Create Bed Record"
        }
    }

    private func next() {
        Haptics.tap()
        if page < 3 { withAnimation { page += 1 } } else { finish() }
    }

    private func finish() {
        data.defaultMaterial = material
        data.defaultSoilMix = soilMix
        applyStartMode()
        Haptics.success()
        hasCompletedOnboarding = true
    }

    private func applyStartMode() {
        switch startMode {
        case .useSample:
            if data.beds.isEmpty { data.loadSampleData() }
        case .startEmpty:
            break
        case .createNow:
            guard data.beds.isEmpty else { return }
            var bed = Bed(title: title.isEmpty ? "My First Bed" : title, material: material,
                          lengthCm: length, widthCm: width, heightCm: height, count: max(1, count))
            bed.boardHeightCm = material.defaultBoardHeightCm
            bed.thicknessCm = material.defaultThicknessCm
            bed.fillDepthCm = min(height, fillDepth)
            bed.soilMix = soilMix
            bed.priority = priority
            bed.cleared = true; bed.leveled = true
            bed.status = .building
            data.addBed(bed)
        }
    }
}

// MARK: - O1 Bed Material (tap card -> burst, texture/highlight changes)

private struct O1Material: View {
    @Binding var material: BedMaterial
    @State private var burstAt: BedMaterial? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                OnboardHeader(icon: "rectangle.split.3x1.fill", title: "Bed Material",
                              subtitle: "Turn a garden into a clear raised-bed plan. Pick the box material — no sign-up.")
                BedBoxPreview(materialColor: material.faceColor, fillFraction: 0.4)
                    .padding(.horizontal, 30)

                VStack(spacing: 12) {
                    ForEach(BedMaterial.allCases) { mat in
                        ZStack {
                            Button {
                                Haptics.tap()
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { material = mat }
                                burstAt = mat
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                                    if burstAt == mat { burstAt = nil }
                                }
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: mat.icon).font(.system(size: 24))
                                        .foregroundColor(material == mat ? .white : mat.faceColor)
                                        .frame(width: 44)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(mat.label).font(.system(size: 16, weight: .bold, design: .rounded))
                                            .foregroundColor(material == mat ? .white : AppColor.textHeading)
                                        Text("\(Int(mat.defaultBoardHeightCm)) cm course · \(Int(mat.stockLengthCm)) cm stock")
                                            .font(.system(size: 12, design: .rounded))
                                            .foregroundColor(material == mat ? .white.opacity(0.85) : AppColor.textSecondary)
                                    }
                                    Spacer()
                                    if material == mat {
                                        Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 16)
                                .background(RoundedRectangle(cornerRadius: 14)
                                    .fill(material == mat ? AppColor.action : AppColor.card))
                                .overlay(RoundedRectangle(cornerRadius: 14)
                                    .stroke(material == mat ? Color.clear : AppColor.border, lineWidth: 1))
                                .shadow(color: material == mat ? AppColor.orangeGlow : .clear, radius: 12)
                            }
                            .buttonStyle(PlainButtonStyle())
                            if burstAt == mat { ParticleBurst() }
                        }
                    }
                }
                .padding(.horizontal, 20)
                Color.clear.frame(height: 10)
            }
            .padding(.top, 10)
        }
    }
}

// MARK: - O2 Bed Size (drag pad stretches the box)

private struct O2Size: View {
    @Binding var length: Double
    @Binding var width: Double
    @Binding var height: Double
    @Binding var count: Int
    let material: BedMaterial

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                OnboardHeader(icon: "ruler.fill", title: "Bed Size",
                              subtitle: "Set the bed size and how many. Drag the pad — the box stretches, and taller boxes fill deeper.")

                // Drag pad: horizontal -> width, vertical -> height
                SizeDragPad(width: $width, height: $height, material: material)
                    .padding(.horizontal, 24)

                HStack(spacing: 10) {
                    ForEach(BedSizePreset.allCases) { preset in
                        Button {
                            Haptics.tap()
                            let d = preset.dims
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                length = d.0; width = d.1; height = d.2
                            }
                        } label: {
                            Text(preset.label).font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(AppColor.textBody)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(AppColor.card))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.border, lineWidth: 1))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 20)

                Card {
                    VStack(spacing: 14) {
                        AppSlider(title: "Length", value: $length, range: 60...300, step: 5, suffix: "cm")
                        AppSlider(title: "Width", value: $width, range: 40...160, step: 5, suffix: "cm", accent: AppColor.action)
                        AppSlider(title: "Height", value: $height, range: 15...60, step: 5, suffix: "cm", accent: AppColor.timber)
                        CounterRow(title: "Bed count", subtitle: "Identical beds", icon: "square.on.square",
                                   value: $count, range: 1...20)
                    }
                }
                .padding(.horizontal, 20)
                Color.clear.frame(height: 10)
            }
            .padding(.top, 10)
        }
    }
}

private struct SizeDragPad: View {
    @Binding var width: Double      // 40...160 cm
    @Binding var height: Double     // 15...60 cm
    let material: BedMaterial

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let bw = CGFloat((width - 40) / 120) * (w * 0.7) + w * 0.25
            let bh = CGFloat((height - 15) / 45) * (h * 0.5) + h * 0.3
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(AppColor.chartBg)
                // the box
                RoundedRectangle(cornerRadius: 8)
                    .fill(material.faceColor.opacity(0.25))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(material.faceColor, lineWidth: 6))
                    .frame(width: bw, height: bh)
                    .overlay(
                        VStack(spacing: 2) {
                            Text("\(Int(width)) × \(Int(height)) cm")
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .foregroundColor(AppColor.textHeading)
                            Text("drag to resize").font(.system(size: 10, design: .rounded))
                                .foregroundColor(AppColor.textSecondary)
                        })
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: bw)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: bh)
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(material.faceColor)
                    .position(x: w/2 + bw/2 - 12, y: h/2 + bh/2 - 12)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { v in
                        let dw = Double(v.translation.width) * 0.4
                        let dh = Double(-v.translation.height) * 0.25
                        width = min(160, max(40, width + dw * 0.06))
                        height = min(60, max(15, height + dh * 0.06))
                    })
        }
        .frame(height: 200)
    }
}

// MARK: - O3 Soil Fill (slider scrub -> live cubic + mix layers)

private struct O3SoilFill: View {
    let length: Double
    let width: Double
    let height: Double
    let count: Int
    @Binding var fillDepth: Double
    @Binding var soilMix: SoilMix
    let material: BedMaterial

    private var effectiveDepth: Double { min(height, fillDepth) }
    private var fraction: Double { height > 0 ? effectiveDepth / height : 0 }
    private var cubic: Double {
        (length / 100) * (width / 100) * (effectiveDepth / 100) * Double(max(1, count))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                OnboardHeader(icon: "square.fill.on.square.fill", title: "Soil Fill",
                              subtitle: "Fill the bed and see the soil volume. Scrub the fill depth — the box fills and the cubes climb.")

                HStack(spacing: 14) {
                    BedBoxPreview(materialColor: material.faceColor, fillFraction: fraction)
                        .frame(maxWidth: .infinity)
                    VStack(spacing: 4) {
                        Text(String(format: "%.2f", cubic))
                            .font(.system(size: 30, weight: .heavy, design: .monospaced))
                            .foregroundColor(AppColor.volume)
                        Text("m³ to fill").font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(AppColor.textSecondary)
                    }
                    .frame(width: 110)
                }
                .padding(.horizontal, 20)

                Card {
                    VStack(spacing: 14) {
                        AppSlider(title: "Fill depth", value: $fillDepth, range: 10...max(15, height), step: 1,
                                  suffix: "cm", accent: AppColor.volume)
                        FieldLabel("Soil mix")
                        SoilLayerPreview(mix: soilMix)
                        ChipPicker(title: nil, items: SoilMix.allCases, selection: $soilMix,
                                   label: { $0.label }, icon: { $0.icon }, accent: AppColor.bedGreen)
                    }
                }
                .padding(.horizontal, 20)
                Color.clear.frame(height: 10)
            }
            .padding(.top, 10)
        }
    }
}

// MARK: - O4 First Bed Record (long-press to choose start mode)

private struct O4Record: View {
    @Binding var title: String
    @Binding var priority: Priority
    @Binding var startMode: StartMode

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                OnboardHeader(icon: "tray.and.arrow.down.fill", title: "First Bed Record",
                              subtitle: "Create one bed now or start empty. Press & hold a mode to choose it.")

                Card {
                    VStack(spacing: 14) {
                        AppTextField(title: "Bed title", text: $title, placeholder: "e.g. Tomato Long Bed", icon: "textformat")
                        FieldLabel("Priority")
                        HStack(spacing: 8) {
                            ForEach(Priority.allCases) { p in
                                Button { Haptics.tap(); priority = p } label: {
                                    Text(p.label).font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundColor(priority == p ? .white : AppColor.textBody)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(priority == p ? p.color : AppColor.backgroundAlt))
                                }.buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)

                VStack(spacing: 10) {
                    ForEach(StartMode.allCases) { mode in
                        let on = startMode == mode
                        HStack(spacing: 12) {
                            IconBadge(icon: mode.icon, color: on ? .white : AppColor.primary, size: 38)
                                .background(on ? AppColor.primary.opacity(0.0) : Color.clear)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(mode.label).font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(on ? .white : AppColor.textHeading)
                                Text(mode.detail).font(.system(size: 12, design: .rounded))
                                    .foregroundColor(on ? .white.opacity(0.85) : AppColor.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(on ? AppColor.primary : AppColor.card))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(on ? Color.clear : AppColor.border, lineWidth: 1))
                        .scaleEffect(on ? 1.02 : 1.0)
                        .onLongPressGesture(minimumDuration: 0.25) {
                            Haptics.success()
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { startMode = mode }
                        }
                        .animation(.spring(response: 0.3), value: on)
                    }
                }
                .padding(.horizontal, 20)
                Color.clear.frame(height: 10)
            }
            .padding(.top, 10)
        }
    }
}

// MARK: - Shared onboarding pieces

private struct OnboardHeader: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 38, weight: .bold))
                .foregroundColor(AppColor.primary).shadow(color: AppColor.blueGlow, radius: 10)
            Text(title).font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundColor(AppColor.textHeading)
            Text(subtitle).font(.system(size: 14, design: .rounded)).foregroundColor(AppColor.textSecondary)
                .multilineTextAlignment(.center).padding(.horizontal, 26)
        }
    }
}

private struct ParticleBurst: View {
    @State private var go = false
    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Circle().fill(AppColor.secondary).frame(width: 6, height: 6)
                    .offset(x: go ? cos(Double(i)/8 * .pi*2) * 46 : 0,
                            y: go ? sin(Double(i)/8 * .pi*2) * 46 : 0)
                    .opacity(go ? 0 : 1)
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.55)) { go = true } }
        .onDisappear { go = false }
        .allowsHitTesting(false)
    }
}
