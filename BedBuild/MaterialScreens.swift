import SwiftUI

// MARK: - Material hub

struct MaterialHubScreen: View {
    @EnvironmentObject var data: AppData

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    if data.beds.isEmpty {
                        Card { EmptyStateView(icon: "rectangle.split.3x1.fill", title: "Nothing to total yet", message: "Add beds in the Beds tab — the full material list and cost build automatically.") }
                            .padding(.horizontal, 16)
                    } else {
                        let totals = gardenTotals()
                        Card {
                            VStack(spacing: 12) {
                                SectionHeader(title: "Garden totals", subtitle: "Across \(data.totalBeds) beds", icon: "sum", accent: AppColor.primary)
                                HStack(spacing: 10) {
                                    StatPill(title: "Boards", value: "\(totals.boards)", color: AppColor.board, icon: "rectangle.split.3x1.fill")
                                    StatPill(title: "Posts", value: "\(totals.posts)", color: AppColor.primary, icon: "square.grid.2x2")
                                }
                                HStack(spacing: 10) {
                                    StatPill(title: "Fixings", value: "\(totals.fixings)", color: AppColor.secondary, icon: "wrench.adjustable.fill")
                                    StatPill(title: "Soil", value: data.fmtVol(data.totalSoilVolume), color: AppColor.volume, icon: "square.fill.on.square.fill")
                                }
                            }
                        }
                        .padding(.horizontal, 16)

                        let cost = CostEngine.estimate(beds: data.beds, prices: data.prices, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
                        Card(accent: AppColor.action.opacity(0.5)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("ESTIMATED TOTAL").font(.system(size: 11, weight: .heavy, design: .rounded)).foregroundColor(AppColor.textSecondary)
                                    Text(data.money(cost.total)).font(.system(size: 28, weight: .heavy, design: .rounded)).foregroundColor(AppColor.action)
                                }
                                Spacer()
                                Image(systemName: "creditcard.fill").font(.system(size: 30)).foregroundColor(AppColor.action.opacity(0.4))
                            }
                        }
                        .padding(.horizontal, 16)

                        Card {
                            VStack(spacing: 0) {
                                MatLink(icon: "list.bullet.rectangle.fill", color: AppColor.primary, title: "Material List", subtitle: "Full buy list", dest: AnyView(MaterialListScreen()))
                                MatLink(icon: "creditcard.fill", color: AppColor.action, title: "Cost Estimate", subtitle: data.money(cost.total), dest: AnyView(CostEstimateScreen()), last: true)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
        }
        .navigationTitle("Material")
    }

    private func gardenTotals() -> (boards: Int, posts: Int, fixings: Int) {
        var b = 0, p = 0, f = 0
        for bed in data.beds {
            let r = BoardEngine.compute(bed: bed)
            b += r.boardsTotal; p += r.postsTotal; f += r.fixingsTotal
        }
        return (b, p, f)
    }
}

struct MatLink: View {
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

// MARK: - 11 Material List

struct MaterialListScreen: View {
    @EnvironmentObject var data: AppData
    @State private var toastMsg: String? = nil
    @State private var showShare = false
    @State private var shareURL: URL?

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    let lines = MaterialEngine.list(beds: data.beds, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
                    if lines.isEmpty {
                        Card { EmptyStateView(icon: "list.bullet.rectangle", title: "Empty list", message: "Add beds to build the raised-bed material list.") }
                            .padding(.horizontal, 16)
                    } else {
                        ForEach(groups(lines), id: \.self) { group in
                            Card {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: group, icon: groupIcon(group), accent: groupColor(group))
                                    ForEach(lines.filter { $0.group == group }) { line in
                                        ValueRow(label: line.item, value: line.quantity, color: groupColor(group))
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                        }

                        VStack(spacing: 10) {
                            AppButton(title: "Build List", icon: "list.bullet.rectangle.fill", kind: .primary) {
                                toastMsg = "\(lines.count) line items"; Haptics.success()
                            }
                            AppButton(title: "Share List", icon: "square.and.arrow.up", kind: .secondary) { shareList(lines) }
                            NavigationLink(destination: CostEstimateScreen()) { navLabel("Open Cost Estimate", icon: "creditcard.fill") }
                                .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)
                    }
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Material List")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShare) { if let url = shareURL { ShareSheet(items: [url]) } }
    }

    private func groups(_ lines: [MaterialEngine.Line]) -> [String] {
        var seen: [String] = []
        for l in lines where !seen.contains(l.group) { seen.append(l.group) }
        return seen
    }
    private func groupIcon(_ g: String) -> String {
        switch g {
        case "Boards & posts": return "rectangle.split.3x1.fill"
        case "Soil & mix": return "square.fill.on.square.fill"
        case "Membrane & mesh": return "square.grid.3x3.fill"
        default: return "drop.fill"
        }
    }
    private func groupColor(_ g: String) -> Color {
        switch g {
        case "Boards & posts": return AppColor.timber
        case "Soil & mix": return AppColor.volume
        case "Membrane & mesh": return AppColor.bedGreen
        default: return AppColor.primary
        }
    }

    private func shareList(_ lines: [MaterialEngine.Line]) {
        var text = "Bed Build — Material List\n\n"
        for g in groups(lines) {
            text += "\(g):\n"
            for l in lines.filter({ $0.group == g }) { text += "  • \(l.item): \(l.quantity)\n" }
            text += "\n"
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BedBuild-Materials.txt")
        do { try text.data(using: .utf8)?.write(to: url, options: .atomic); shareURL = url; showShare = true; Haptics.success() }
        catch { }
    }
}

// MARK: - 12 Cost Estimate

struct CostEstimateScreen: View {
    @EnvironmentObject var data: AppData
    @State private var toastMsg: String? = nil
    @State private var currencyText = "$"
    @State private var showPrices = false

    private var pricesBinding: Binding<UnitPrices> {
        Binding(get: { data.prices }, set: { data.prices = $0 })
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    let cost = CostEngine.estimate(beds: data.beds, prices: data.prices, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
                    Card(accent: AppColor.action.opacity(0.5)) {
                        VStack(spacing: 10) {
                            ForEach(cost.lines) { line in
                                ValueRow(label: line.label, value: data.money(line.amount))
                            }
                            Rectangle().fill(AppColor.divider).frame(height: 1)
                            ValueRow(label: "Subtotal", value: data.money(cost.subtotal), strong: true)
                            ValueRow(label: "Reserve (10%)", value: data.money(cost.reserve), color: AppColor.secondary)
                            Rectangle().fill(AppColor.divider).frame(height: 1)
                            ValueRow(label: "Total", value: data.money(cost.total), color: AppColor.action, strong: true)
                        }
                    }
                    .padding(.horizontal, 16)

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                FieldLabel("Currency symbol")
                                Spacer()
                                TextField("$", text: $currencyText)
                                    .multilineTextAlignment(.trailing).frame(width: 60)
                                    .foregroundColor(AppColor.textHeading)
                                    .onChange(of: currencyText) { nv in data.currency = nv.isEmpty ? "$" : String(nv.prefix(3)) }
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(AppColor.backgroundAlt))
                            }
                            Button { withAnimation { showPrices.toggle() } } label: {
                                HStack {
                                    Text(showPrices ? "Hide unit prices" : "Edit unit prices").font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(AppColor.primary)
                                    Spacer()
                                    Image(systemName: showPrices ? "chevron.up" : "chevron.down").foregroundColor(AppColor.primary)
                                }
                            }.buttonStyle(PlainButtonStyle())
                            if showPrices {
                                AppSlider(title: "Timber board", value: pricesBinding.timberBoard, range: 2...40, step: 1, suffix: data.currency)
                                AppSlider(title: "Sleeper", value: pricesBinding.sleeper, range: 8...80, step: 1, suffix: data.currency, accent: AppColor.timber)
                                AppSlider(title: "Metal panel", value: pricesBinding.metalPanel, range: 5...60, step: 1, suffix: data.currency)
                                AppSlider(title: "Corner post", value: pricesBinding.cornerPost, range: 1...30, step: 1, suffix: data.currency)
                                AppSlider(title: "Soil per m³ (bulk)", value: pricesBinding.soilBulkM3, range: 10...90, step: 1, suffix: data.currency, accent: AppColor.volume)
                                AppSlider(title: "Soil per bag", value: pricesBinding.soilBag, range: 1...15, step: 1, suffix: data.currency, accent: AppColor.volume)
                                AppSlider(title: "Drip per bed", value: pricesBinding.dripPerBed, range: 4...40, step: 1, suffix: data.currency, accent: AppColor.primary)
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    VStack(spacing: 10) {
                        AppButton(title: "Calculate Cost", icon: "function", kind: .primary) {
                            toastMsg = "Total \(data.money(cost.total))"; Haptics.success()
                        }
                        NavigationLink(destination: LayoutBoardScreen()) { navLabel("Open Layout Board", icon: "rectangle.dashed") }
                            .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 16)
                    Color.clear.frame(height: 40)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Cost Estimate")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { currencyText = data.currency }
    }
}
