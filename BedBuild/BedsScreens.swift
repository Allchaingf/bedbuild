import SwiftUI

// MARK: - Shared toast

struct ToastView: View {
    let text: String
    var icon: String = "checkmark.circle.fill"
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold))
            Text(text).font(.system(size: 14, weight: .bold, design: .rounded))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Capsule().fill(AppColor.ok))
        .shadow(color: AppColor.shadow, radius: 10, y: 4)
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        ZStack(alignment: .bottom) {
            self
            if let m = message.wrappedValue {
                ToastView(text: m)
                    .padding(.bottom, 100)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                            withAnimation { message.wrappedValue = nil }
                        }
                    }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: message.wrappedValue)
    }
}

// MARK: - Shared bed picker bar (used by Soil / Material / Layout hubs)

struct BedPickerBar: View {
    @EnvironmentObject var data: AppData
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(data.beds) { bed in
                    let on = data.selectedBedID == bed.id
                    Button { Haptics.tap(); data.selectedBedID = bed.id } label: {
                        Text(bed.title).font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(on ? .white : AppColor.textBody)
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(on ? AppColor.primary : AppColor.card))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Color.clear : AppColor.border, lineWidth: 1))
                    }.buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Bed row card

struct BedRowCard: View {
    @EnvironmentObject var data: AppData
    let bed: Bed
    var body: some View {
        Card {
            HStack(spacing: 14) {
                BedBoxPreview(materialColor: bed.material.faceColor,
                              fillFraction: min(1, bed.fillDepthCm / max(1, bed.heightCm)),
                              height: 74)
                    .frame(width: 96)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(bed.title).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading).lineLimit(1)
                        if bed.count > 1 {
                            Text("×\(bed.count)").font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundColor(AppColor.primary)
                        }
                    }
                    Text("\(Int(bed.lengthCm))×\(Int(bed.widthCm))×\(Int(bed.heightCm)) cm · \(bed.material.short)")
                        .font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                    HStack(spacing: 8) {
                        StatusDot(color: bed.status.color, label: bed.status.label)
                        Text(data.fmtVol(bed.totalVolumeM3)).font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundColor(AppColor.volume)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(AppColor.textInactive)
            }
        }
    }
}

struct StatusDot: View {
    let color: Color
    let label: String
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(color)
        }
    }
}

// MARK: - Beds hub

struct BedsHubScreen: View {
    @EnvironmentObject var data: AppData
    @State private var showCapture = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    // Summary
                    Card {
                        VStack(spacing: 14) {
                            HStack(spacing: 10) {
                                StatPill(title: "Beds", value: "\(data.totalBeds)", color: AppColor.primary, icon: "square.grid.2x2.fill")
                                StatPill(title: "Soil", value: data.fmtVol(data.totalSoilVolume), color: AppColor.volume, icon: "square.fill.on.square.fill")
                                StatPill(title: "Area", value: String(format: "%.1f m²", data.totalArea), color: AppColor.timber, icon: "ruler")
                            }
                            ReadinessBar(percent: data.readinessPercent)
                        }
                    }
                    .padding(.horizontal, 16)

                    if data.beds.isEmpty {
                        Card {
                            EmptyStateView(icon: "square.stack.3d.up",
                                           title: "No beds yet",
                                           message: "Capture your first raised bed — size, material, soil and access all flow from here.",
                                           actionTitle: "Add Bed") { showCapture = true }
                        }
                        .padding(.horizontal, 16)
                    } else {
                        HStack {
                            Text("Your beds").font(AppFont.sectionTitle).foregroundColor(AppColor.textHeading)
                            Spacer()
                            Text("\(data.beds.count) record\(data.beds.count == 1 ? "" : "s")")
                                .font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                        }
                        .padding(.horizontal, 20)

                        ForEach(data.beds) { bed in
                            NavigationLink(destination: BedDetailScreen(bedID: bed.id)) {
                                BedRowCard(bed: bed)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .padding(.horizontal, 16)
                        }

                        AppButton(title: "Add Bed", icon: "plus", kind: .action, fill: false) { showCapture = true }
                            .padding(.top, 4)
                    }

                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
        }
        .navigationTitle("Beds")
        .navigationBarItems(
            leading: NavigationLink(destination: SettingsScreen()) {
                Image(systemName: "gearshape.fill").font(.system(size: 17, weight: .semibold)).foregroundColor(AppColor.primary)
            },
            trailing: Button { Haptics.tap(); showCapture = true } label: {
                Image(systemName: "plus.circle.fill").font(.system(size: 20, weight: .semibold)).foregroundColor(AppColor.action)
            })
        .sheet(isPresented: $showCapture) { BedCaptureScreen() }
    }
}

// MARK: - 01 Bed Capture (create / edit core size)

struct BedCaptureScreen: View {
    @EnvironmentObject var data: AppData
    @Environment(\.presentationMode) var presentation
    var editingBedID: UUID? = nil

    @State private var title = "New Bed"
    @State private var length: Double = 200
    @State private var width: Double = 100
    @State private var height: Double = 40
    @State private var count: Int = 1
    @State private var tolerance: Double = 5
    @State private var loaded = false

    private var volume: Double {
        (length/100) * (width/100) * (min(height, height)/100) * Double(max(1, count))
    }

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        Card {
                            VStack(spacing: 14) {
                                AppTextField(title: "Project / Bed", text: $title, placeholder: "e.g. Tomato Long Bed", icon: "textformat")
                                BedBoxPreview(materialColor: (data.bed(editingBedID)?.material ?? data.defaultMaterial).faceColor,
                                              fillFraction: 0.5, height: 130)
                                ValueRow(label: "Footprint", value: String(format: "%.2f m²", (length/100)*(width/100)), color: AppColor.timber)
                                ValueRow(label: "Box volume", value: String(format: "%.2f m³", volume), color: AppColor.volume, strong: true)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 14) {
                                AppSlider(title: "Length", value: $length, range: 60...300, step: 5, suffix: "cm")
                                AppSlider(title: "Width", value: $width, range: 40...160, step: 5, suffix: "cm", accent: AppColor.action)
                                AppSlider(title: "Height", value: $height, range: 15...60, step: 5, suffix: "cm", accent: AppColor.timber)
                                CounterRow(title: "Bed count", subtitle: "Identical beds in this record", icon: "square.on.square",
                                           value: $count, range: 1...50)
                                AppSlider(title: "Tolerance", value: $tolerance, range: 0...15, step: 1, suffix: "%", accent: AppColor.secondary)
                            }
                        }
                        .padding(.horizontal, 16)

                        VStack(spacing: 10) {
                            AppButton(title: editingBedID == nil ? "Lock Bed" : "Update Bed", icon: "lock.fill", kind: .primary) { save(keepOpen: false) }
                            if editingBedID == nil {
                                AppButton(title: "Keep Measure (add another)", icon: "plus", kind: .secondary) { save(keepOpen: true) }
                            }
                            AppButton(title: "Clear Fields", icon: "arrow.counterclockwise", kind: .ghost) { clear() }
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 20)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationTitle(editingBedID == nil ? "Bed Capture" : "Edit Bed")
            .navigationBarItems(trailing: Button("Done") { presentation.wrappedValue.dismiss() })
            .onAppear(perform: loadIfNeeded)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        if let id = editingBedID, let b = data.bed(id) {
            title = b.title; length = b.lengthCm; width = b.widthCm
            height = b.heightCm; count = b.count; tolerance = b.tolerancePct
        }
    }

    private func clear() {
        Haptics.tap()
        title = "New Bed"; length = 200; width = 100; height = 40; count = 1; tolerance = 5
    }

    private func save(keepOpen: Bool) {
        if let id = editingBedID, var b = data.bed(id) {
            b.title = title.isEmpty ? "Bed" : title
            b.lengthCm = length; b.widthCm = width; b.heightCm = height
            b.count = max(1, count); b.tolerancePct = tolerance
            if b.fillDepthCm > height { b.fillDepthCm = height }
            data.updateBed(b)
            Haptics.success()
            presentation.wrappedValue.dismiss()
            return
        }
        var bed = Bed(title: title.isEmpty ? "Bed" : title, material: data.defaultMaterial,
                      lengthCm: length, widthCm: width, heightCm: height, count: max(1, count))
        bed.tolerancePct = tolerance
        bed.boardHeightCm = data.defaultMaterial.defaultBoardHeightCm
        bed.thicknessCm = data.defaultMaterial.defaultThicknessCm
        bed.soilMix = data.defaultSoilMix
        bed.fillDepthCm = min(height, max(10, height - 5))
        data.addBed(bed)
        Haptics.success()
        if keepOpen { clear() } else { presentation.wrappedValue.dismiss() }
    }
}

// MARK: - 16 Bed Detail (per-bed workspace)

struct BedDetailScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var showEdit = false
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            if let bed = data.bed(bedID) {
                ScrollView {
                    VStack(spacing: 14) {
                        // Passport card
                        Card {
                            VStack(spacing: 12) {
                                BedBoxPreview(materialColor: bed.material.faceColor,
                                              fillFraction: min(1, bed.fillDepthCm / max(1, bed.heightCm)),
                                              height: 150)
                                HStack {
                                    StatusDot(color: bed.status.color, label: bed.status.label)
                                    Spacer()
                                    Text(bed.priority.label.uppercased())
                                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8).padding(.vertical, 3)
                                        .background(Capsule().fill(bed.priority.color))
                                }
                                ReadinessBar(percent: bed.buildProgress * 100, label: "Build progress")
                            }
                        }
                        .padding(.horizontal, 16)

                        // Key figures
                        Card {
                            VStack(spacing: 8) {
                                ValueRow(label: "Size", value: "\(Int(bed.lengthCm))×\(Int(bed.widthCm))×\(Int(bed.heightCm)) cm")
                                ValueRow(label: "Material", value: bed.material.label, color: AppColor.timber)
                                ValueRow(label: "Soil volume", value: data.fmtVol(bed.totalVolumeM3), color: AppColor.volume, strong: true)
                                let boards = BoardEngine.compute(bed: bed)
                                ValueRow(label: "Boards", value: "\(boards.boardsTotal) · \(boards.layers) course\(boards.layers == 1 ? "" : "s")", color: AppColor.board)
                                ValueRow(label: "Mix", value: bed.soilMix.label, color: AppColor.bedGreen)
                                if !bed.notes.isEmpty {
                                    ValueRow(label: "Notes", value: bed.notes)
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        // Status control (live)
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Status", icon: bed.status.icon, accent: bed.status.color)
                                HStack(spacing: 8) {
                                    ForEach(BedStatus.allCases) { s in
                                        Button {
                                            Haptics.tap()
                                            if var b = data.bed(bedID) { b.status = s; data.updateBed(b) }
                                        } label: {
                                            Text(s.label).font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundColor(bed.status == s ? .white : AppColor.textBody)
                                                .frame(maxWidth: .infinity).padding(.vertical, 9)
                                                .background(RoundedRectangle(cornerRadius: 10).fill(bed.status == s ? s.color : AppColor.backgroundAlt))
                                        }.buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        // Workflow links
                        Card {
                            VStack(spacing: 0) {
                                SectionHeader(title: "Build the bed", subtitle: "Step through every detail", icon: "list.bullet.rectangle.fill")
                                    .padding(.bottom, 6)
                                DetailLink(icon: "rectangle.split.3x1.fill", color: AppColor.timber, title: "Bed Material", subtitle: "\(bed.material.label) · \(Int(bed.boardHeightCm)) cm", dest: AnyView(BedMaterialScreen(bedID: bedID)))
                                DetailLink(icon: "number.square.fill", color: AppColor.board, title: "Board & Corner Count", subtitle: "Boards, courses, posts, fixings", dest: AnyView(BoardCountScreen(bedID: bedID)))
                                DetailLink(icon: "square.fill.on.square.fill", color: AppColor.volume, title: "Soil Volume", subtitle: data.fmtVol(bed.totalVolumeM3), dest: AnyView(SoilVolumeScreen(bedID: bedID)))
                                DetailLink(icon: "arrow.left.and.right", color: AppColor.primary, title: "Reach & Width", subtitle: "\(Int(bed.widthCm)) cm · \(bed.accessSides.label)", dest: AnyView(ReachWidthScreen(bedID: bedID)))
                                DetailLink(icon: "square.3.layers.3d.down.right", color: AppColor.soil, title: "Liner & Base", subtitle: baseSummary(bed), dest: AnyView(LinerBaseScreen(bedID: bedID)))
                                DetailLink(icon: "level.fill", color: AppColor.warn, title: "Drainage & Levelling", subtitle: "Slope \(Int(bed.slopePct))% · \(bed.drainHoles) holes", dest: AnyView(DrainageLevelScreen(bedID: bedID)))
                                DetailLink(icon: "drop.fill", color: AppColor.primary, title: "Irrigation", subtitle: bed.dripLine ? "Drip on" : "No drip", dest: AnyView(IrrigationScreen(bedID: bedID)))
                                DetailLink(icon: "arrow.up.arrow.down.square.fill", color: AppColor.path, title: "Build Sequence", subtitle: "\(Int(bed.buildProgress*100))% done", dest: AnyView(BuildSequenceScreen(bedID: bedID)))
                                DetailLink(icon: "camera.fill", color: AppColor.bedGreen, title: "Site Photo & Markup", subtitle: "\(data.markups(for: bedID).count) marked", dest: AnyView(SitePhotoScreen(bedID: bedID)))
                                DetailLink(icon: "exclamationmark.triangle.fill", color: AppColor.action, title: "Defect & Settling Notes", subtitle: "\(data.notes(for: bedID).count) logged", dest: AnyView(SettlingNotesScreen(bedID: bedID)))
                                DetailLink(icon: "signature", color: AppColor.ok, title: "Approval & Reminders", subtitle: "Sign-off & nudges", dest: AnyView(ApprovalScreen(bedID: bedID)), last: true)
                            }
                        }
                        .padding(.horizontal, 16)

                        // Actions
                        VStack(spacing: 10) {
                            AppButton(title: "Update Bed", icon: "pencil", kind: .primary) { showEdit = true }
                            HStack(spacing: 10) {
                                AppButton(title: "Duplicate", icon: "plus.square.on.square", kind: .secondary) {
                                    data.duplicateBed(bed); toastMsg = "Bed duplicated"
                                }
                                NavigationLink(destination: ReportsHubScreen()) {
                                    HStack(spacing: 9) {
                                        Image(systemName: "doc.text.fill").font(.system(size: 15, weight: .bold))
                                        Text("Reports").font(.system(size: 16, weight: .bold, design: .rounded))
                                    }
                                    .foregroundColor(AppColor.primary)
                                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 15).fill(AppColor.card))
                                    .overlay(RoundedRectangle(cornerRadius: 15).stroke(AppColor.border, lineWidth: 1.2))
                                }.buttonStyle(PlainButtonStyle())
                            }
                            AppButton(title: "Delete Bed", icon: "trash", kind: .danger) {
                                data.deleteBed(bed)
                            }
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 90)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
                .sheet(isPresented: $showEdit) { BedCaptureScreen(editingBedID: bedID) }
            } else {
                EmptyStateView(icon: "square.dashed", title: "Bed removed", message: "This bed is no longer available.")
            }
        }
        .navigationTitle(data.bed(bedID)?.title ?? "Bed")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func baseSummary(_ bed: Bed) -> String {
        var parts: [String] = []
        if bed.weedMembrane { parts.append("membrane") }
        if bed.rodentMesh { parts.append("mesh") }
        if bed.drainage { parts.append("drainage") }
        return parts.isEmpty ? "Not set" : parts.joined(separator: " · ")
    }
}

struct DetailLink: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    let dest: AnyView
    var last: Bool = false
    var body: some View {
        NavigationLink(destination: dest) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    IconBadge(icon: icon, color: color, size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColor.textHeading)
                        Text(subtitle).font(.system(size: 12, design: .rounded)).foregroundColor(AppColor.textSecondary).lineLimit(1)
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

// MARK: - 03 Bed Material

struct BedMaterialScreen: View {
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
                                SectionHeader(title: "Bed material", subtitle: "Pick material and board height", icon: "rectangle.split.3x1.fill", accent: AppColor.timber)
                                BedBoxPreview(materialColor: bed.material.faceColor, fillFraction: 0.45, height: 120)
                                ChipPicker(title: "Material", items: BedMaterial.allCases, selection: binding.material,
                                           label: { $0.label }, icon: { $0.icon }, accent: AppColor.timber)
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 14) {
                                AppSlider(title: "Board height (course)", value: binding.boardHeightCm, range: 10...40, step: 1, suffix: "cm", accent: AppColor.timber)
                                AppSlider(title: "Thickness", value: binding.thicknessCm, range: 1...15, step: 0.5, suffix: "cm", accent: AppColor.soil)
                                AppSlider(title: "Coverage / treatment", value: binding.coveragePct, range: 0...100, step: 5, suffix: "%", accent: AppColor.secondary)
                                let layers = max(1, Int((bed.heightCm / max(1, bed.boardHeightCm)).rounded(.up)))
                                ValueRow(label: "Courses to reach \(Int(bed.heightCm)) cm", value: "\(layers)", color: AppColor.board, strong: true)
                                ValueRow(label: "Stock length", value: "\(Int(bed.material.stockLengthCm)) cm")
                            }
                        }
                        .padding(.horizontal, 16)

                        VStack(spacing: 10) {
                            AppButton(title: "Apply Material", icon: "checkmark", kind: .primary) {
                                data.log(.materialSet, title: "Material set", detail: "\(bed.material.label) on \(bed.title)")
                                toastMsg = "Material applied"; Haptics.success()
                            }
                            NavigationLink(destination: BoardCountScreen(bedID: bedID)) {
                                navLabel("Open Board & Corner Count", icon: "number.square.fill")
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
        .navigationTitle("Bed Material")
        .navigationBarTitleDisplayMode(.inline)
    }
}

func navLabel(_ title: String, icon: String) -> some View {
    HStack(spacing: 9) {
        Image(systemName: icon).font(.system(size: 15, weight: .bold))
        Text(title).font(.system(size: 16, weight: .bold, design: .rounded))
        Spacer()
        Image(systemName: "arrow.right").font(.system(size: 13, weight: .bold))
    }
    .foregroundColor(AppColor.primary)
    .padding(.vertical, 14).padding(.horizontal, 18)
    .background(RoundedRectangle(cornerRadius: 15).fill(AppColor.primary.opacity(0.12)))
}

// MARK: - 04 Board & Corner Count

struct BoardCountScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            if let binding = data.bedBinding(bedID) {
                let bed = binding.wrappedValue
                let r = BoardEngine.compute(bed: bed)
                ScrollView {
                    VStack(spacing: 16) {
                        Card {
                            VStack(spacing: 12) {
                                SectionHeader(title: "Board & corner count", subtitle: "Per bed, then ×\(bed.count)", icon: "number.square.fill", accent: AppColor.board)
                                HStack(spacing: 10) {
                                    StatPill(title: "Boards/bed", value: "\(r.boardsPerBed)", color: AppColor.board, icon: "rectangle.split.3x1.fill")
                                    StatPill(title: "Courses", value: "\(r.layers)", color: AppColor.timber, icon: "square.3.layers.3d")
                                }
                                HStack(spacing: 10) {
                                    StatPill(title: "Corner posts", value: "\(r.cornerPostsPerBed)", color: AppColor.primary, icon: "square.grid.2x2")
                                    StatPill(title: "Fixings", value: "\(r.fixingsPerBed)", color: AppColor.secondary, icon: "wrench.adjustable.fill")
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 14) {
                                AppSlider(title: "Board height (course)", value: binding.boardHeightCm, range: 10...40, step: 1, suffix: "cm", accent: AppColor.timber)
                                CounterRow(title: "Bed count", icon: "square.on.square", value: binding.count, range: 1...50)
                                ValueRow(label: "Perimeter", value: String(format: "%.2f m", r.perimeterM))
                                ValueRow(label: "Linear board / bed", value: String(format: "%.1f m", r.linearMetresPerBed))
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 8) {
                                SectionHeader(title: "Garden total", icon: "sum", accent: AppColor.primary)
                                ValueRow(label: "Boards / sleepers", value: "\(r.boardsTotal) pcs", color: AppColor.board, strong: true)
                                ValueRow(label: "Corner posts", value: "\(r.postsTotal) pcs")
                                ValueRow(label: "Fixings", value: "\(r.fixingsTotal) pcs")
                            }
                        }
                        .padding(.horizontal, 16)

                        VStack(spacing: 10) {
                            AppButton(title: "Calculate Boards", icon: "function", kind: .primary) {
                                toastMsg = "\(r.boardsTotal) boards · \(r.postsTotal) posts"; Haptics.success()
                            }
                            NavigationLink(destination: SoilVolumeScreen(bedID: bedID)) {
                                navLabel("Open Soil Volume", icon: "square.fill.on.square.fill")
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
        .navigationTitle("Boards & Corners")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 02 Site Photo & Markup

struct SitePhotoScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID

    @State private var area = ""
    @State private var condition: SiteCondition = .sun
    @State private var severity = 2
    @State private var caption = ""
    @State private var photoFile: String?
    @State private var showPicker = false
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 16) {
                    Card {
                        VStack(spacing: 12) {
                            SectionHeader(title: "Site photo & markup", subtitle: "Mark sun, slope, existing beds", icon: "camera.fill", accent: AppColor.bedGreen)
                            PhotoThumb(file: photoFile, height: 170)
                            AppButton(title: photoFile == nil ? "Add Photo" : "Replace Photo", icon: "camera.fill", kind: .secondary) { showPicker = true }
                        }
                    }
                    .padding(.horizontal, 16)

                    Card {
                        VStack(spacing: 14) {
                            AppTextField(title: "Mark area", text: $area, placeholder: "e.g. South fence line", icon: "mappin")
                            ChipPicker(title: "Condition", items: SiteCondition.allCases, selection: $condition,
                                       label: { $0.label }, icon: { $0.icon }, accent: condition.color)
                            CounterRow(title: "Severity", subtitle: "1 fine — 5 problem", icon: "gauge.with.dots.needle.67percent", value: $severity, range: 1...5, accent: AppColor.action)
                            AppTextField(title: "Caption", text: $caption, placeholder: "Optional note", icon: "note.text")
                            AppButton(title: "Pin Markup", icon: "mappin.and.ellipse", kind: .primary) { pin() }
                        }
                    }
                    .padding(.horizontal, 16)

                    let items = data.markups(for: bedID)
                    if !items.isEmpty {
                        Card {
                            VStack(spacing: 10) {
                                SectionHeader(title: "Markups", subtitle: "\(items.count) pinned", icon: "list.bullet")
                                ForEach(items) { m in
                                    HStack(spacing: 12) {
                                        IconBadge(icon: m.condition.icon, color: m.condition.color, size: 34)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(m.area.isEmpty ? m.condition.label : m.area).font(AppFont.value).foregroundColor(AppColor.textHeading)
                                            if !m.caption.isEmpty { Text(m.caption).font(AppFont.caption).foregroundColor(AppColor.textSecondary) }
                                        }
                                        Spacer()
                                        Button { data.deleteMarkup(m); Haptics.warning() } label: {
                                            Image(systemName: "trash").foregroundColor(AppColor.error)
                                        }
                                    }
                                    if m.id != items.last?.id { Rectangle().fill(AppColor.divider).frame(height: 1) }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Site Photo")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPicker) { ImagePicker { img in photoFile = PhotoStore.save(img) } }
    }

    private func pin() {
        let m = SiteMarkup(bedID: bedID, photoFile: photoFile, area: area, condition: condition, severity: severity, caption: caption)
        data.addMarkup(m)
        Haptics.success(); toastMsg = "Markup pinned"
        area = ""; caption = ""; severity = 2; photoFile = nil
    }
}

// MARK: - 15 Defect & Settling Notes

struct SettlingNotesScreen: View {
    @EnvironmentObject var data: AppData
    let bedID: UUID

    @State private var type: SettlingIssue = .soilSettling
    @State private var severity = 3
    @State private var note = ""
    @State private var fix = ""
    @State private var photoFile: String?
    @State private var showPicker = false
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 16) {
                    Card {
                        VStack(spacing: 14) {
                            SectionHeader(title: "Log an issue", subtitle: "Bowing, rot, settling, skew", icon: "exclamationmark.triangle.fill", accent: AppColor.action)
                            PhotoThumb(file: photoFile, height: 150)
                            AppButton(title: photoFile == nil ? "Add Photo" : "Replace Photo", icon: "camera.fill", kind: .secondary) { showPicker = true }
                            ChipPicker(title: "Issue type", items: SettlingIssue.allCases, selection: $type,
                                       label: { $0.label }, icon: { $0.icon }, accent: AppColor.action)
                            CounterRow(title: "Severity", subtitle: "1 minor — 5 critical", icon: "gauge.with.dots.needle.67percent", value: $severity, range: 1...5, accent: severityColor)
                            AppTextField(title: "Note", text: $note, placeholder: "What happened", icon: "note.text")
                            AppTextField(title: "Fix action", text: $fix, placeholder: type.fixHint, icon: "wrench.and.screwdriver")
                            AppButton(title: "Pin Issue", icon: "mappin", kind: .primary) { pin() }
                        }
                    }
                    .padding(.horizontal, 16)

                    let items = data.notes(for: bedID)
                    if items.isEmpty {
                        Card { EmptyStateView(icon: "checkmark.seal", title: "No issues logged", message: "Bowing, rot and soil settling you record will show here.") }
                            .padding(.horizontal, 16)
                    } else {
                        ForEach(items) { n in
                            Card(accent: n.color.opacity(0.5)) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 10) {
                                        IconBadge(icon: n.type.icon, color: n.color, size: 34)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(n.type.label).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading)
                                            Text("Severity \(n.severity) · \(bbShortDate.string(from: n.createdAt))").font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                                        }
                                        Spacer()
                                        Button { data.deleteNote(n); Haptics.warning() } label: {
                                            Image(systemName: "trash").foregroundColor(AppColor.error)
                                        }
                                    }
                                    if !n.note.isEmpty { Text(n.note).font(AppFont.body(13)).foregroundColor(AppColor.textBody) }
                                    if !n.fixAction.isEmpty {
                                        HStack(spacing: 6) {
                                            Image(systemName: "wrench.and.screwdriver.fill").font(.system(size: 11)).foregroundColor(AppColor.ok)
                                            Text(n.fixAction).font(AppFont.caption).foregroundColor(AppColor.ok)
                                        }
                                    }
                                    if PhotoStore.load(n.photoFile) != nil { PhotoThumb(file: n.photoFile, height: 130) }
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Settling Notes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPicker) { ImagePicker { img in photoFile = PhotoStore.save(img) } }
    }

    private var severityColor: Color {
        switch severity { case 1: return AppColor.ok; case 2,3: return AppColor.warn; case 4: return AppColor.action; default: return AppColor.error }
    }

    private func pin() {
        let n = SettlingNote(bedID: bedID, type: type, severity: severity, note: note,
                             fixAction: fix.isEmpty ? type.fixHint : fix, photoFile: photoFile)
        data.addNote(n)
        Haptics.success(); toastMsg = "Issue logged"
        note = ""; fix = ""; severity = 3; photoFile = nil
    }
}
