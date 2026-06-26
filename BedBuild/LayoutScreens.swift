import SwiftUI

// MARK: - 08 Layout & Paths (hub)

struct LayoutHubScreen: View {
    @EnvironmentObject var data: AppData
    @State private var toastMsg: String? = nil

    private var layoutBinding: Binding<LayoutPlan> {
        Binding(get: { data.layout }, set: { data.layout = $0 })
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Garden layout", subtitle: "Beds, paths & sun", icon: "square.grid.3x3.fill", accent: AppColor.path)
                            GardenGrid(beds: data.beds, plan: data.layout)
                                .frame(height: 230)
                            HStack(spacing: 14) {
                                LegendDot(color: AppColor.timber, label: "Bed")
                                LegendDot(color: AppColor.path, label: "Path")
                                LegendDot(color: AppColor.secondary, label: "Sun")
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            CounterRow(title: "Bed grid columns", icon: "rectangle.split.3x1", value: layoutBinding.gridCols, range: 1...5, accent: AppColor.path)
                            AppSlider(title: "Path width", value: layoutBinding.pathWidthCm, range: 30...120, step: 5, suffix: "cm", accent: AppColor.path)
                            AppToggleRow(title: "Wheelbarrow access", subtitle: data.layout.pathWidthCm >= 60 ? "Paths clear a barrow" : "Paths too narrow", icon: "cart.fill", isOn: layoutBinding.wheelbarrowAccess, accent: AppColor.primary)
                            ChipPicker(title: "Sun orientation", items: SunOrientation.allCases, selection: layoutBinding.sunOrientation,
                                       label: { $0.label }, icon: { $0.icon }, accent: AppColor.secondary)
                            Text(data.layout.sunOrientation.detail).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                        }
                    }
                    .padding(.horizontal, 16)

                    if data.layout.pathWidthCm < 60 && data.layout.wheelbarrowAccess {
                        WarnBanner(text: "Paths under 60 cm won't fit a wheelbarrow — widen them or turn off barrow access.").padding(.horizontal, 16)
                    }

                    VStack(spacing: 10) {
                        AppButton(title: "Build Layout", icon: "square.grid.3x3.fill", kind: .primary) {
                            data.log(.layoutBuilt, title: "Layout built",
                                     detail: "\(data.beds.count) beds · \(Int(data.layout.pathWidthCm)) cm paths · \(data.layout.sunOrientation.label)")
                            toastMsg = "Layout built"; Haptics.success()
                        }
                        NavigationLink(destination: LayoutBoardScreen()) { navLabel("Open Layout Board", icon: "rectangle.dashed") }
                            .buttonStyle(PlainButtonStyle())
                        if let bed = data.selectedBed {
                            NavigationLink(destination: DrainageLevelScreen(bedID: bed.id)) { navLabel("Open Drainage & Level", icon: "level.fill") }
                                .buttonStyle(PlainButtonStyle())
                            NavigationLink(destination: BuildSequenceScreen(bedID: bed.id)) { navLabel("Open Build Sequence", icon: "arrow.up.arrow.down.square.fill") }
                                .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Layout")
    }
}

struct LegendDot: View {
    let color: Color; let label: String
    var body: some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 12, height: 12)
            Text(label).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColor.textSecondary)
        }
    }
}

struct GardenGrid: View {
    let beds: [Bed]
    let plan: LayoutPlan
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let cols = max(1, plan.gridCols)
            let units = beds.flatMap { bed in Array(repeating: bed, count: max(1, bed.count)) }
            let rows = max(1, Int(ceil(Double(units.count) / Double(cols))))
            let gap: CGFloat = max(6, CGFloat(plan.pathWidthCm / 120) * 22)
            let cellW = (w - gap * CGFloat(cols + 1)) / CGFloat(cols)
            let cellH = (h - gap * CGFloat(rows + 1) - 16) / CGFloat(rows)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12).fill(AppColor.path.opacity(0.18))
                ForEach(Array(units.enumerated()), id: \.offset) { idx, bed in
                    let r = idx / cols, c = idx % cols
                    let x = gap + CGFloat(c) * (cellW + gap)
                    let y = gap + CGFloat(r) * (cellH + gap)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(bed.material.faceColor.opacity(0.7))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(bed.material.faceColor, lineWidth: 2))
                        .overlay(Text(bed.title).font(.system(size: 9, weight: .bold, design: .rounded)).foregroundColor(.white).padding(2).lineLimit(1))
                        .frame(width: max(10, cellW), height: max(10, cellH))
                        .position(x: x + cellW/2, y: y + cellH/2)
                }
                // sun marker
                Image(systemName: "sun.max.fill").font(.system(size: 18)).foregroundColor(AppColor.secondary)
                    .position(x: w - 20, y: 18)
                Image(systemName: plan.sunOrientation.icon).font(.system(size: 12, weight: .bold)).foregroundColor(AppColor.secondary)
                    .position(x: w - 20, y: 40)
                if units.isEmpty {
                    Text("Add beds to see the layout").font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                        .frame(width: w, height: h)
                }
            }
        }
    }
}

// MARK: - 13 Layout Board (free placement)

struct LayoutBoardScreen: View {
    @EnvironmentObject var data: AppData
    @State private var kind: LayoutKind = .bed
    @State private var snap = true
    @State private var note = ""
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Layout board", subtitle: "Tap to drop, drag to move", icon: "rectangle.dashed", accent: AppColor.primary)
                            LayoutCanvas(items: Binding(get: { data.layout.items }, set: { data.layout.items = $0 }),
                                         kind: kind, snap: snap)
                                .frame(height: 300)
                        }
                    }
                    .padding(.horizontal, 16)

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            ChipPicker(title: "Item to place", items: LayoutKind.allCases, selection: $kind,
                                       label: { $0.label }, icon: { $0.icon }, accent: kind.color)
                            AppToggleRow(title: "Snap to grid", icon: "grid", isOn: $snap)
                            AppTextField(title: "Notes", text: $note, placeholder: "Plan notes", icon: "note.text")
                            InfoNote(text: "Long-press an item to remove it.")
                        }
                    }
                    .padding(.horizontal, 16)

                    VStack(spacing: 10) {
                        AppButton(title: "Place Items", icon: "plus", kind: .primary) {
                            var items = data.layout.items
                            items.append(LayoutItem(kind: kind, x: 0.5, y: 0.4, label: kind.label))
                            data.layout.items = items
                            toastMsg = "\(kind.label) placed"; Haptics.success()
                        }
                        AppButton(title: "Keep Layout", icon: "checkmark", kind: .secondary) {
                            data.layout.canvasNote = note
                            data.log(.layoutBuilt, title: "Layout saved", detail: "\(data.layout.items.count) items")
                            toastMsg = "Layout kept"; Haptics.success()
                        }
                        AppButton(title: "Clear Fields", icon: "trash", kind: .ghost) {
                            data.layout.items = []; note = ""; Haptics.warning(); toastMsg = "Board cleared"
                        }
                        NavigationLink(destination: BuildSequenceScreenSelected()) { navLabel("Open Build Sequence", icon: "arrow.up.arrow.down.square.fill") }
                            .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 16)
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Layout Board")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { note = data.layout.canvasNote }
    }
}

struct LayoutCanvas: View {
    @Binding var items: [LayoutItem]
    let kind: LayoutKind
    let snap: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(AppColor.chartBg)
                // grid lines
                ForEach(1..<4) { i in
                    Path { p in
                        let x = w * CGFloat(i) / 4
                        p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: h))
                    }.stroke(AppColor.border.opacity(0.5), lineWidth: 1)
                    Path { p in
                        let y = h * CGFloat(i) / 4
                        p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y))
                    }.stroke(AppColor.border.opacity(0.5), lineWidth: 1)
                }
                ForEach(items) { item in
                    let idx = items.firstIndex(of: item)
                    LayoutNode(item: item)
                        .position(x: CGFloat(item.x) * w, y: CGFloat(item.y) * h)
                        .gesture(
                            DragGesture()
                                .onChanged { v in
                                    guard let i = idx else { return }
                                    var nx = Double(v.location.x / max(1, w))
                                    var ny = Double(v.location.y / max(1, h))
                                    nx = min(1, max(0, nx)); ny = min(1, max(0, ny))
                                    if snap { nx = (nx * 8).rounded() / 8; ny = (ny * 8).rounded() / 8 }
                                    items[i].x = nx; items[i].y = ny
                                })
                        .onLongPressGesture {
                            Haptics.warning()
                            if let i = idx { items.remove(at: i) }
                        }
                }
                if items.isEmpty {
                    Text("Tap “Place Items” to add a \(kind.label.lowercased())")
                        .font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                }
            }
        }
    }
}

struct LayoutNode: View {
    let item: LayoutItem
    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: item.kind.icon).font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10).fill(item.kind.color))
                .shadow(color: AppColor.shadow, radius: 4, y: 2)
            Text(item.label).font(.system(size: 9, weight: .bold, design: .rounded)).foregroundColor(AppColor.textBody)
        }
    }
}

/// Build sequence for the currently selected bed (used from Layout Board).
struct BuildSequenceScreenSelected: View {
    @EnvironmentObject var data: AppData
    var body: some View {
        Group {
            if let bed = data.selectedBed {
                BuildSequenceScreen(bedID: bed.id)
            } else {
                ZStack {
                    ScreenBackground()
                    EmptyStateView(icon: "square.dashed", title: "No bed selected", message: "Add a bed first to plan its build sequence.")
                }.navigationTitle("Build Sequence")
            }
        }
    }
}

// MARK: - 14 Build Sequence

struct BuildSequenceScreen: View {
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
                            VStack(spacing: 12) {
                                SectionHeader(title: "Build in order", subtitle: "Level before filling", icon: "arrow.up.arrow.down.square.fill", accent: AppColor.path)
                                ReadinessBar(percent: bed.buildProgress * 100, label: "Sequence progress")
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 0) {
                                SeqStep(index: 1, title: "Clear the site", subtitle: "Remove turf & weeds", on: binding.cleared, color: AppColor.bedGreen)
                                SeqStep(index: 2, title: "Level the ground", subtitle: "Even base on the slope", on: binding.leveled, color: AppColor.warn)
                                SeqStep(index: 3, title: "Build the frame", subtitle: "Boards & corner posts", on: binding.frameBuilt, color: AppColor.timber)
                                SeqStep(index: 4, title: "Lay liner & base", subtitle: "Membrane / mesh / drainage", on: binding.linerIn, color: AppColor.soil)
                                SeqStep(index: 5, title: "Fill with soil", subtitle: data.fmtVol(bed.totalVolumeM3), on: binding.soilFilled, color: AppColor.volume)
                                SeqStep(index: 6, title: "Plant up", subtitle: "Sow & transplant", on: binding.planted, color: AppColor.bedGreen, last: true)
                            }
                        }
                        .padding(.horizontal, 16)

                        VStack(spacing: 10) {
                            AppButton(title: "Set Sequence", icon: "checkmark", kind: .primary) {
                                if var b = data.bed(bedID) {
                                    if b.soilFilled && b.planted { b.status = .done }
                                    else if b.soilFilled { b.status = .filled }
                                    else if b.frameBuilt { b.status = .building }
                                    data.updateBed(b)
                                }
                                toastMsg = "Sequence saved"; Haptics.success()
                            }
                            NavigationLink(destination: SettlingNotesScreen(bedID: bedID)) { navLabel("Open Defect Note", icon: "exclamationmark.triangle.fill") }
                                .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                        Color.clear.frame(height: 40)
                    }
                    .padding(.top, 8)
                }
                .toast($toastMsg)
            }
        }
        .navigationTitle("Build Sequence")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SeqStep: View {
    let index: Int
    let title: String
    let subtitle: String
    @Binding var on: Bool
    let color: Color
    var last: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { Haptics.tap(); withAnimation(.spring(response: 0.3)) { on.toggle() } } label: {
                    ZStack {
                        Circle().fill(on ? color : AppColor.backgroundAlt).frame(width: 34, height: 34)
                        if on { Image(systemName: "checkmark").font(.system(size: 15, weight: .heavy)).foregroundColor(.white) }
                        else { Text("\(index)").font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundColor(AppColor.textSecondary) }
                    }
                }.buttonStyle(PlainButtonStyle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(on ? AppColor.textHeading : AppColor.textBody)
                    Text(subtitle).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                }
                Spacer()
                if on { Image(systemName: "checkmark.seal.fill").foregroundColor(color) }
            }
            .padding(.vertical, 10)
            if !last { Rectangle().fill(AppColor.divider).frame(height: 1) }
        }
    }
}
