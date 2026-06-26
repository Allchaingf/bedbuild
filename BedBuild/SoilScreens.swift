import SwiftUI

// MARK: - Soil hub

struct SoilHubScreen: View {
    @EnvironmentObject var data: AppData

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(spacing: 12) {
                            HStack(spacing: 10) {
                                StatPill(title: "Total soil", value: data.fmtVol(data.totalSoilVolume), color: AppColor.volume, icon: "square.fill.on.square.fill")
                                StatPill(title: "Beds", value: "\(data.totalBeds)", color: AppColor.primary, icon: "square.grid.2x2.fill")
                            }
                            InfoNote(text: "Soil volume = length × width × fill depth, then split by mix and ordered with a settling buffer.")
                        }
                    }
                    .padding(.horizontal, 16)

                    if data.beds.isEmpty {
                        Card { EmptyStateView(icon: "square.fill.on.square.fill", title: "No beds yet", message: "Add a bed in the Beds tab to calculate soil, reach and drainage.") }
                            .padding(.horizontal, 16)
                    } else {
                        FieldLabel("Choose bed").padding(.horizontal, 20).frame(maxWidth: .infinity, alignment: .leading)
                        BedPickerBar()

                        if let bed = data.selectedBed {
                            let v = SoilVolumeEngine.compute(bed: bed, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
                            Card {
                                VStack(spacing: 12) {
                                    HStack(spacing: 14) {
                                        BedBoxPreview(materialColor: bed.material.faceColor,
                                                      fillFraction: min(1, bed.fillDepthCm / max(1, bed.heightCm)), height: 110)
                                            .frame(maxWidth: .infinity)
                                        VStack(spacing: 2) {
                                            Text(String(format: "%.2f", v.orderM3)).font(.system(size: 26, weight: .heavy, design: .monospaced)).foregroundColor(AppColor.volume)
                                            Text("m³ to order").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColor.textSecondary)
                                        }.frame(width: 100)
                                    }
                                    ValueRow(label: "In bags", value: "\(v.bags) × \(Int(data.bagLiters)) L", color: AppColor.primary, strong: true)
                                }
                            }
                            .padding(.horizontal, 16)

                            Card {
                                VStack(spacing: 0) {
                                    SoilLink(icon: "square.fill.on.square.fill", color: AppColor.volume, title: "Soil Volume", subtitle: data.fmtVol(bed.totalVolumeM3), dest: AnyView(SoilVolumeScreen(bedID: bed.id)))
                                    SoilLink(icon: "arrow.left.and.right", color: AppColor.primary, title: "Reach & Width", subtitle: "\(Int(bed.widthCm)) cm wide", dest: AnyView(ReachWidthScreen(bedID: bed.id)))
                                    SoilLink(icon: "square.3.layers.3d.down.right", color: AppColor.soil, title: "Liner & Base", subtitle: bed.weedMembrane ? "Membrane set" : "Open base", dest: AnyView(LinerBaseScreen(bedID: bed.id)))
                                    SoilLink(icon: "level.fill", color: AppColor.warn, title: "Drainage & Levelling", subtitle: "Slope \(Int(bed.slopePct))%", dest: AnyView(DrainageLevelScreen(bedID: bed.id)))
                                    SoilLink(icon: "drop.fill", color: AppColor.primary, title: "Irrigation", subtitle: bed.dripLine ? "Drip on" : "No drip", dest: AnyView(IrrigationScreen(bedID: bed.id)), last: true)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
        }
        .navigationTitle("Soil")
    }
}

struct SoilLink: View {
    let icon: String; let color: Color; let title: String; let subtitle: String; let dest: AnyView
    var last: Bool = false
    var body: some View {
        NavigationLink(destination: dest) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    IconBadge(icon: icon, color: color, size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColor.textHeading)
                        Text(subtitle).font(.system(size: 12, design: .rounded)).foregroundColor(AppColor.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(AppColor.textInactive)
                }
                .padding(.vertical, 10)
                if !last { Rectangle().fill(AppColor.divider).frame(height: 1) }
            }
        }.buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 05 Soil Volume (core)

struct SoilVolumeScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var toastMsg: String? = nil
    @State private var useBulk = false

    var body: some View {
        ZStack {
            ScreenBackground()
            if let binding = data.bedBinding(bedID) {
                let bed = binding.wrappedValue
                let v = SoilVolumeEngine.compute(bed: bed, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
                ScrollView {
                    VStack(spacing: 16) {
                        Card(accent: AppColor.volume.opacity(0.5)) {
                            VStack(spacing: 12) {
                                HStack(spacing: 14) {
                                    BedBoxPreview(materialColor: bed.material.faceColor,
                                                  fillFraction: min(1, bed.fillDepthCm / max(1, bed.heightCm)), height: 130)
                                        .frame(maxWidth: .infinity)
                                    VStack(spacing: 2) {
                                        Text(String(format: "%.2f", v.orderM3)).font(.system(size: 30, weight: .heavy, design: .monospaced)).foregroundColor(AppColor.volume)
                                        Text("m³").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(AppColor.textSecondary)
                                        Text("to order").font(.system(size: 11, design: .rounded)).foregroundColor(AppColor.textInactive)
                                    }.frame(width: 96)
                                }
                                Text(v.note).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 14) {
                                AppSlider(title: "Fill depth", value: binding.fillDepthCm, range: 5...max(10, bed.heightCm), step: 1, suffix: "cm", accent: AppColor.volume)
                                ChipPicker(title: "Soil mix", items: SoilMix.allCases, selection: binding.soilMix,
                                           label: { $0.label }, icon: { $0.icon }, accent: AppColor.bedGreen)
                                SoilLayerPreview(mix: bed.soilMix)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 8) {
                                SectionHeader(title: "Order as", icon: "shippingbox.fill", accent: AppColor.primary)
                                HStack(spacing: 8) {
                                    OrderToggle(title: "Bags", detail: "\(v.bags) × \(Int(data.bagLiters)) L", on: !useBulk) { useBulk = false }
                                    OrderToggle(title: "Bulk", detail: String(format: "%.2f m³ loose", v.bulkM3), on: useBulk) { useBulk = true }
                                }
                                ValueRow(label: "Per bed", value: String(format: "%.2f m³", v.perBedM3))
                                ValueRow(label: "Net (×\(v.count))", value: String(format: "%.2f m³", v.netM3))
                                ValueRow(label: "Settling buffer (\(Int(data.orderBufferPct))%)", value: String(format: "+%.2f m³", v.bufferM3), color: AppColor.secondary)
                                ValueRow(label: "Approx weight", value: String(format: "%.0f kg", v.weightKg))
                            }
                        }
                        .padding(.horizontal, 16)

                        if !v.components.isEmpty {
                            Card {
                                VStack(spacing: 8) {
                                    SectionHeader(title: "Mix breakdown", icon: "chart.pie.fill", accent: AppColor.bedGreen)
                                    ForEach(v.components) { c in
                                        ValueRow(label: "\(c.label) (\(Int(c.fraction*100))%)", value: String(format: "%.2f m³", c.volumeM3), color: AppColor.bedGreen)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                        }

                        VStack(spacing: 10) {
                            AppButton(title: "Calculate Soil", icon: "function", kind: .primary) {
                                toastMsg = "\(data.fmtVol(v.orderM3)) · \(v.bags) bags"; Haptics.success()
                            }
                            NavigationLink(destination: ReachWidthScreen(bedID: bedID)) {
                                navLabel("Open Reach & Width", icon: "arrow.left.and.right")
                            }.buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 40)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
            }
        }
        .navigationTitle("Soil Volume")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct OrderToggle: View {
    let title: String; let detail: String; let on: Bool; let action: () -> Void
    var body: some View {
        Button { Haptics.tap(); action() } label: {
            VStack(spacing: 3) {
                Text(title).font(.system(size: 14, weight: .heavy, design: .rounded))
                Text(detail).font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .foregroundColor(on ? .white : AppColor.textBody)
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(on ? AppColor.primary : AppColor.backgroundAlt))
        }.buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 06 Reach & Width

struct ReachWidthScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            if let binding = data.bedBinding(bedID) {
                let bed = binding.wrappedValue
                let r = ReachWidthEngine.check(bed: bed)
                ScrollView {
                    VStack(spacing: 16) {
                        Card(accent: (r.isGood ? AppColor.ok : AppColor.warn).opacity(0.5)) {
                            VStack(spacing: 12) {
                                ReachDiagram(bed: bed, result: r)
                                HStack(spacing: 8) {
                                    Image(systemName: r.centreReachable ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundColor(r.centreReachable ? AppColor.ok : AppColor.warn)
                                    Text(r.verdict).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading)
                                    Spacer()
                                }
                                Text(r.advice).font(AppFont.body(13)).foregroundColor(AppColor.textBody)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 14) {
                                AppSlider(title: "Bed width", value: binding.widthCm, range: 40...160, step: 5, suffix: "cm", accent: AppColor.action)
                                ChipPicker(title: "Access sides", items: AccessSides.allCases, selection: binding.accessSides,
                                           label: { $0.label }, icon: { $0.icon })
                                AppSlider(title: "Reach limit (arm)", value: binding.reachLimitCm, range: 40...90, step: 1, suffix: "cm")
                                AppSlider(title: "Path width", value: binding.pathWidthCm, range: 30...120, step: 5, suffix: "cm", accent: AppColor.path)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 8) {
                                ValueRow(label: "Reachable span", value: "\(Int(r.reachableCm)) cm", color: AppColor.primary)
                                ValueRow(label: "Recommended max width", value: "\(Int(r.recommendedMaxWidthCm)) cm", strong: true)
                                ValueRow(label: "Wheelbarrow path", value: r.pathOk ? "OK (≥60 cm)" : "Too narrow", color: r.pathOk ? AppColor.ok : AppColor.warn)
                            }
                        }
                        .padding(.horizontal, 16)

                        if !r.pathOk {
                            WarnBanner(text: "Paths under 60 cm won't clear a wheelbarrow — widen to at least 60 cm.").padding(.horizontal, 16)
                        }

                        VStack(spacing: 10) {
                            AppButton(title: "Check Reach", icon: "hand.point.up.left.fill", kind: .primary) {
                                toastMsg = r.centreReachable ? "Centre within reach" : "Too wide — narrow it"; Haptics.success()
                            }
                            NavigationLink(destination: LinerBaseScreen(bedID: bedID)) {
                                navLabel("Open Liner & Base", icon: "square.3.layers.3d.down.right")
                            }.buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 40)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
            }
        }
        .navigationTitle("Reach & Width")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReachDiagram: View {
    let bed: Bed
    let result: ReachResult
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let bedW = min(w * 0.7, w * CGFloat(bed.widthCm / 160))
            let bedX = (w - bedW) / 2
            let midY = h * 0.5
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(AppColor.chartBg)
                // bed (top-down)
                RoundedRectangle(cornerRadius: 6).fill(AppColor.soil.opacity(0.6))
                    .frame(width: bedW, height: h * 0.4)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(bed.material.faceColor, lineWidth: 4))
                    .position(x: w/2, y: midY)
                // reach arrows
                reachArrow(fromX: bedX - 6, toX: bedX + bedW * (bed.accessSides == .two ? 0.5 : 1.0), y: midY, color: result.centreReachable ? AppColor.ok : AppColor.error)
                if bed.accessSides == .two {
                    reachArrow(fromX: bedX + bedW + 6, toX: bedX + bedW * 0.5, y: midY, color: result.centreReachable ? AppColor.ok : AppColor.error)
                }
                Text("\(Int(bed.widthCm)) cm").font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundColor(AppColor.textHeading)
                    .position(x: w/2, y: midY + h * 0.28)
            }
        }
        .frame(height: 120)
    }
    private func reachArrow(fromX: CGFloat, toX: CGFloat, y: CGFloat, color: Color) -> some View {
        Path { p in
            p.move(to: CGPoint(x: fromX, y: y))
            p.addLine(to: CGPoint(x: toX, y: y))
        }
        .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4]))
        .overlay(Circle().fill(color).frame(width: 8, height: 8).position(x: toX, y: y))
    }
}

// MARK: - 07 Liner & Base

struct LinerBaseScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            if let binding = data.bedBinding(bedID) {
                let bed = binding.wrappedValue
                ScrollView {
                    VStack(spacing: 16) {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                SectionHeader(title: "Base & liner", subtitle: "Stop weeds, protect timber, drain", icon: "square.3.layers.3d.down.right", accent: AppColor.soil)
                                AppToggleRow(title: "Weed membrane", subtitle: "Blocks weeds from below", icon: "square.grid.3x3.fill", isOn: binding.weedMembrane, accent: AppColor.bedGreen)
                                Rectangle().fill(AppColor.divider).frame(height: 1)
                                AppToggleRow(title: "Timber liner", subtitle: "Plastic liner extends board life", icon: "rectangle.portrait.fill", isOn: binding.liner, accent: AppColor.timber)
                                Rectangle().fill(AppColor.divider).frame(height: 1)
                                AppToggleRow(title: "Rodent mesh", subtitle: "Hardware cloth at the base", icon: "square.grid.4x3.fill", isOn: binding.rodentMesh, accent: AppColor.primary)
                                Rectangle().fill(AppColor.divider).frame(height: 1)
                                AppToggleRow(title: "Drainage layer", subtitle: "Gravel / rubble base", icon: "drop.triangle.fill", isOn: binding.drainage, accent: AppColor.warn)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 8) {
                                SectionHeader(title: "Coverage", icon: "ruler", accent: AppColor.primary)
                                let area = bed.areaM2 * Double(max(1, bed.count))
                                if bed.weedMembrane || bed.liner {
                                    ValueRow(label: "Membrane / liner", value: String(format: "%.1f m²", area), color: AppColor.bedGreen, strong: true)
                                }
                                if bed.rodentMesh { ValueRow(label: "Rodent mesh", value: String(format: "%.1f m²", area), color: AppColor.primary) }
                                if !bed.weedMembrane && !bed.liner && !bed.rodentMesh {
                                    Text("No base layers selected.").font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        VStack(spacing: 10) {
                            AppButton(title: "Set Base", icon: "checkmark", kind: .primary) {
                                if var b = data.bed(bedID) { b.linerIn = b.weedMembrane || b.liner || b.rodentMesh; data.updateBed(b) }
                                toastMsg = "Base set"; Haptics.success()
                            }
                            NavigationLink(destination: LayoutHubScreen()) {
                                navLabel("Open Layout & Paths", icon: "square.grid.3x3.fill")
                            }.buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 40)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
            }
        }
        .navigationTitle("Liner & Base")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 09 Drainage & Levelling

struct DrainageLevelScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var toastMsg: String? = nil

    private let levelMethods = ["Dig-in low side", "Pack-up low side", "Stepped terraces", "Gravel level pad"]
    private let basePreps = ["Tamped gravel", "Sand bed", "Bare soil", "Paving slabs"]

    var body: some View {
        ZStack {
            ScreenBackground()
            if let binding = data.bedBinding(bedID) {
                let bed = binding.wrappedValue
                ScrollView {
                    VStack(spacing: 16) {
                        Card {
                            VStack(spacing: 12) {
                                SectionHeader(title: "Level on slope", subtitle: "Even box, water moves away", icon: "level.fill", accent: AppColor.warn)
                                SlopeDiagram(slopePct: bed.slopePct)
                                AppSlider(title: "Ground slope", value: binding.slopePct, range: 0...20, step: 1, suffix: "%", accent: AppColor.warn)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                PickList(title: "Level method", options: levelMethods, selection: binding.levelMethod, accent: AppColor.primary)
                                CounterRow(title: "Drain holes", subtitle: "Weep holes in low boards", icon: "circle.grid.3x3.fill", value: binding.drainHoles, range: 0...20, accent: AppColor.primary)
                                PickList(title: "Base prep", options: basePreps, selection: binding.basePrep, accent: AppColor.soil)
                            }
                        }
                        .padding(.horizontal, 16)

                        if bed.slopePct > 6 {
                            WarnBanner(text: "Over 6% fall — pack up the low side or step the bed so soil sits level and drains evenly.").padding(.horizontal, 16)
                        }

                        VStack(spacing: 10) {
                            AppButton(title: "Set Level", icon: "checkmark", kind: .primary) {
                                if var b = data.bed(bedID) { b.leveled = true; data.updateBed(b) }
                                toastMsg = "Levelling set"; Haptics.success()
                            }
                            NavigationLink(destination: IrrigationScreen(bedID: bedID)) {
                                navLabel("Open Irrigation Link", icon: "drop.fill")
                            }.buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 40)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
            }
        }
        .navigationTitle("Drainage & Level")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SlopeDiagram: View {
    let slopePct: Double
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let drop = CGFloat(min(0.6, slopePct / 20 * 0.6)) * h
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(AppColor.chartBg)
                // ground line
                Path { p in
                    p.move(to: CGPoint(x: 16, y: h * 0.6))
                    p.addLine(to: CGPoint(x: w - 16, y: h * 0.6 + drop))
                }
                .stroke(AppColor.soil, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                // level box
                RoundedRectangle(cornerRadius: 4).stroke(AppColor.timber, lineWidth: 5)
                    .frame(width: w * 0.5, height: h * 0.34)
                    .position(x: w/2, y: h * 0.4)
                Text("\(Int(slopePct))% fall").font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundColor(AppColor.warn)
                    .position(x: w/2, y: h * 0.85)
            }
        }
        .frame(height: 110)
    }
}

struct PickList: View {
    let title: String
    let options: [String]
    @Binding var selection: String
    var accent: Color = AppColor.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FieldLabel(title)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(options, id: \.self) { opt in
                        Button { Haptics.tap(); selection = opt } label: {
                            Text(opt).font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(selection == opt ? .white : AppColor.textBody)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 12).fill(selection == opt ? accent : AppColor.backgroundAlt))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(selection == opt ? accent : AppColor.border, lineWidth: 1))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }
}

// MARK: - 10 Irrigation Link

struct IrrigationScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var toastMsg: String? = nil

    private let connections = ["Tap timer", "Rain butt", "Mains + filter", "Hand water"]
    private let schedules = ["Daily AM", "Twice daily", "Every 2 days", "Weekly deep"]

    var body: some View {
        ZStack {
            ScreenBackground()
            if let binding = data.bedBinding(bedID) {
                let bed = binding.wrappedValue
                ScrollView {
                    VStack(spacing: 16) {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                SectionHeader(title: "Drip irrigation", subtitle: "Even water, less waste", icon: "drop.fill", accent: AppColor.primary)
                                AppToggleRow(title: "Drip line on this bed", icon: "drop.fill", isOn: binding.dripLine, accent: AppColor.primary)
                                if bed.dripLine {
                                    AppSlider(title: "Water demand", value: binding.waterDemandL, range: 0...40, step: 1, suffix: "L/day", accent: AppColor.primary)
                                    PickList(title: "Connection", options: connections, selection: binding.connection)
                                    PickList(title: "Schedule", options: schedules, selection: binding.irrigationSchedule, accent: AppColor.secondary)
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        if bed.dripLine {
                            Card {
                                VStack(spacing: 8) {
                                    SectionHeader(title: "Estimate", icon: "chart.bar.fill", accent: AppColor.primary)
                                    ValueRow(label: "Line length", value: String(format: "%.1f m", bed.lengthM * Double(max(1, bed.count))), color: AppColor.primary)
                                    ValueRow(label: "Daily water", value: String(format: "%.0f L", bed.waterDemandL * Double(max(1, bed.count))), strong: true)
                                }
                            }
                            .padding(.horizontal, 16)
                        }

                        VStack(spacing: 10) {
                            AppButton(title: "Set Irrigation", icon: "checkmark", kind: .primary) {
                                toastMsg = bed.dripLine ? "Drip set" : "Drip off"; Haptics.success()
                            }
                            NavigationLink(destination: MaterialListScreen()) {
                                navLabel("Open Material List", icon: "list.bullet.rectangle.fill")
                            }.buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 40)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
            }
        }
        .navigationTitle("Irrigation")
        .navigationBarTitleDisplayMode(.inline)
    }
}
