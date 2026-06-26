import SwiftUI
import UIKit

// MARK: - Reports hub (18 Reports & Export + links)

struct ReportsHubScreen: View {
    @EnvironmentObject var data: AppData

    // include-section flags
    @State private var incBeds = true
    @State private var incSoil = true
    @State private var incMaterial = true
    @State private var incCost = true
    @State private var incLayout = true
    @State private var asPDF = true
    @State private var notes = ""

    @State private var showShare = false
    @State private var shareURL: URL?
    @State private var showPreview = false
    @State private var previewText = ""
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(spacing: 0) {
                            ReportLink(icon: "signature", color: AppColor.ok, title: "Approval & Reminders", subtitle: "\(data.approvals.count) signed · \(data.reminders.count) nudges", dest: AnyView(ApprovalScreen()))
                            ReportLink(icon: "bell.fill", color: AppColor.secondary, title: "Reminders", subtitle: "\(data.reminders.filter{$0.enabled}.count) active", dest: AnyView(RemindersScreen()))
                            ReportLink(icon: "clock.arrow.circlepath", color: AppColor.primary, title: "History", subtitle: "\(data.history.count) events", dest: AnyView(HistoryScreen()), last: true)
                        }
                    }
                    .padding(.horizontal, 16)

                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Build a report", subtitle: "Pick sections, export PDF", icon: "doc.text.fill", accent: AppColor.primary)
                            IncludeToggle(title: "Beds & sizes", on: $incBeds, icon: "square.grid.2x2.fill")
                            IncludeToggle(title: "Soil volume", on: $incSoil, icon: "square.fill.on.square.fill")
                            IncludeToggle(title: "Material list", on: $incMaterial, icon: "list.bullet.rectangle.fill")
                            IncludeToggle(title: "Cost estimate", on: $incCost, icon: "creditcard.fill")
                            IncludeToggle(title: "Layout & paths", on: $incLayout, icon: "square.grid.3x3.fill")
                            AppTextField(title: "Notes", text: $notes, placeholder: "Optional report notes", icon: "note.text")
                            HStack(spacing: 8) {
                                FormatToggle(title: "PDF", on: asPDF) { asPDF = true }
                                FormatToggle(title: "Text", on: !asPDF) { asPDF = false }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    VStack(spacing: 10) {
                        AppButton(title: "Generate Report", icon: "doc.text.magnifyingglass", kind: .primary) {
                            previewText = buildText(); showPreview = true; Haptics.success()
                        }
                        AppButton(title: "Export PDF", icon: "arrow.down.doc.fill", kind: .action) { exportPDF() }
                        AppButton(title: "Share Locally", icon: "square.and.arrow.up", kind: .secondary) { shareLocally() }
                    }
                    .padding(.horizontal, 16)

                    DisclaimerCard()
                        .padding(.horizontal, 16)
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Reports")
        .sheet(isPresented: $showShare) { if let url = shareURL { ShareSheet(items: [url]) } }
        .sheet(isPresented: $showPreview) { ReportPreview(text: previewText) }
    }

    // MARK: build content

    private func sections() -> [PDFReportBuilder.Section] {
        var out: [PDFReportBuilder.Section] = []
        out.append(PDFReportBuilder.Section(title: "Overview", rows: [
            ("Beds", "\(data.totalBeds)"),
            ("Total soil", data.fmtVol(data.totalSoilVolume)),
            ("Total area", String(format: "%.1f m²", data.totalArea)),
            ("Readiness", "\(Int(data.readinessPercent))%"),
        ]))
        if incBeds {
            for bed in data.beds {
                out.append(PDFReportBuilder.Section(title: "Bed — \(bed.title)", rows: [
                    ("Size", "\(Int(bed.lengthCm))×\(Int(bed.widthCm))×\(Int(bed.heightCm)) cm ×\(bed.count)"),
                    ("Material", bed.material.label),
                    ("Status", bed.status.label),
                    ("Soil volume", data.fmtVol(bed.totalVolumeM3)),
                ]))
            }
        }
        if incSoil {
            var rows: [(String, String)] = []
            for bed in data.beds {
                let v = SoilVolumeEngine.compute(bed: bed, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
                rows.append((bed.title, "\(String(format: "%.2f m³", v.orderM3)) · \(v.bags) bags"))
            }
            if !rows.isEmpty { out.append(PDFReportBuilder.Section(title: "Soil to order", rows: rows)) }
        }
        if incMaterial {
            let lines = MaterialEngine.list(beds: data.beds, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
            if !lines.isEmpty { out.append(PDFReportBuilder.Section(title: "Material list", rows: lines.map { ($0.item, $0.quantity) })) }
        }
        if incCost {
            let c = CostEngine.estimate(beds: data.beds, prices: data.prices, bagLiters: data.bagLiters, bufferPct: data.orderBufferPct)
            var rows = c.lines.map { ($0.label, data.money($0.amount)) }
            rows.append(("Reserve", data.money(c.reserve)))
            rows.append(("Total", data.money(c.total)))
            out.append(PDFReportBuilder.Section(title: "Cost estimate", rows: rows))
        }
        if incLayout {
            out.append(PDFReportBuilder.Section(title: "Layout & paths", rows: [
                ("Grid columns", "\(data.layout.gridCols)"),
                ("Path width", "\(Int(data.layout.pathWidthCm)) cm"),
                ("Wheelbarrow access", data.layout.wheelbarrowAccess ? "Yes" : "No"),
                ("Sun orientation", data.layout.sunOrientation.label),
            ]))
        }
        if !notes.isEmpty { out.append(PDFReportBuilder.Section(title: "Notes", rows: [("", notes)])) }
        return out
    }

    private func buildText() -> String {
        var t = "BED BUILD — GARDEN REPORT\n\(bbShortDate.string(from: Date()))\n\n"
        for s in sections() {
            t += "■ \(s.title)\n"
            for r in s.rows { t += r.0.isEmpty ? "  \(r.1)\n" : "  \(r.0): \(r.1)\n" }
            t += "\n"
        }
        return t
    }

    private func exportPDF() {
        let images = data.beds.compactMap { PhotoStore.load($0.photoFile) }
        if let url = PDFReportBuilder.makeReport(title: "Bed Build — Garden Report",
                                                 subtitle: bbShortDate.string(from: Date()),
                                                 sections: sections(), images: images) {
            shareURL = url; showShare = true; Haptics.success()
        } else { toastMsg = "Could not build PDF" }
    }

    private func shareLocally() {
        let text = buildText()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BedBuild-Report.txt")
        do { try text.data(using: .utf8)?.write(to: url, options: .atomic); shareURL = url; showShare = true; Haptics.success() }
        catch { }
    }
}

struct ReportLink: View {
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

struct IncludeToggle: View {
    let title: String
    @Binding var on: Bool
    var icon: String = "checkmark"
    var body: some View {
        Button { Haptics.tap(); on.toggle() } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.square.fill" : "square").font(.system(size: 20)).foregroundColor(on ? AppColor.primary : AppColor.textInactive)
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(AppColor.textSecondary)
                Text(title).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(AppColor.textBody)
                Spacer()
            }
        }.buttonStyle(PlainButtonStyle())
    }
}

struct FormatToggle: View {
    let title: String; let on: Bool; let action: () -> Void
    var body: some View {
        Button { Haptics.tap(); action() } label: {
            Text(title).font(.system(size: 14, weight: .heavy, design: .rounded))
                .foregroundColor(on ? .white : AppColor.textBody)
                .frame(maxWidth: .infinity).padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 12).fill(on ? AppColor.primary : AppColor.backgroundAlt))
        }.buttonStyle(PlainButtonStyle())
    }
}

struct ReportPreview: View {
    @Environment(\.presentationMode) var presentation
    let text: String
    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView {
                    Text(text).font(.system(size: 13, design: .monospaced)).foregroundColor(AppColor.textBody)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                }
            }
            .navigationTitle("Report preview")
            .navigationBarItems(trailing: Button("Done") { presentation.wrappedValue.dismiss() })
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

struct DisclaimerCard: View {
    var body: some View {
        Card {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lock.shield.fill").font(.system(size: 13, weight: .bold)).foregroundColor(AppColor.textInactive)
                Text("Everything stays on this device — records, photos, layouts and PDFs. Export only what you choose. Quantities are estimates; confirm before purchase.")
                    .font(.system(size: 11, weight: .medium, design: .rounded)).foregroundColor(AppColor.textInactive)
            }
        }
    }
}

// MARK: - 17 Approval & Reminders

struct ApprovalScreen: View {
    @EnvironmentObject var data: AppData
    var bedID: UUID? = nil

    @State private var reviewer = ""
    @State private var decision: ApprovalDecision = .approved
    @State private var strokes: [[SPoint]] = []
    @State private var note = ""
    @State private var reminderType: ReminderType = .topUpSoil
    @State private var reminderDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var toastMsg: String? = nil

    private var resolvedBedID: UUID? { bedID ?? data.selectedBed?.id }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Approve the bed", subtitle: data.bedName(resolvedBedID), icon: "signature", accent: AppColor.ok)
                            AppTextField(title: "Reviewer", text: $reviewer, placeholder: "Who signed off", icon: "person.fill")
                            FieldLabel("Decision")
                            HStack(spacing: 8) {
                                ForEach(ApprovalDecision.allCases) { d in
                                    Button { Haptics.tap(); decision = d } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: d.icon).font(.system(size: 13, weight: .bold))
                                            Text(d.label).font(.system(size: 12, weight: .bold, design: .rounded))
                                        }
                                        .foregroundColor(decision == d ? .white : AppColor.textBody)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(decision == d ? d.color : AppColor.backgroundAlt))
                                    }.buttonStyle(PlainButtonStyle())
                                }
                            }
                            FieldLabel("Signature")
                            SignaturePad(strokes: $strokes)
                            Button { Haptics.tap(); strokes = [] } label: {
                                Text("Clear signature").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(AppColor.primary)
                            }
                            AppTextField(title: "Note", text: $note, placeholder: "Sign-off note", icon: "note.text")
                            AppButton(title: "Approve Bed", icon: "checkmark.seal.fill", kind: .primary) { approve() }
                        }
                    }
                    .padding(.horizontal, 16)

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Add a reminder", subtitle: "Real local notification", icon: "bell.badge.fill", accent: AppColor.secondary)
                            ChipPicker(title: "Type", items: ReminderType.allCases, selection: $reminderType,
                                       label: { $0.label }, icon: { $0.icon }, accent: AppColor.secondary)
                            Text(reminderType.detail).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                            DatePicker("Date", selection: $reminderDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(CompactDatePickerStyle()).accentColor(AppColor.primary)
                            AppButton(title: "Add Reminder", icon: "bell.fill", kind: .action) { addReminder() }
                        }
                    }
                    .padding(.horizontal, 16)

                    if !data.approvals.isEmpty {
                        Card {
                            VStack(spacing: 10) {
                                SectionHeader(title: "Sign-offs", icon: "checkmark.seal.fill", accent: AppColor.ok)
                                ForEach(data.approvals.prefix(6)) { a in
                                    HStack(spacing: 10) {
                                        Image(systemName: a.decision.icon).foregroundColor(a.decision.color)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(data.bedName(a.bedID)) · \(a.decision.label)").font(AppFont.value).foregroundColor(AppColor.textHeading)
                                            Text("\(a.reviewer.isEmpty ? "Reviewer" : a.reviewer) · \(bbShortDate.string(from: a.date))").font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                                        }
                                        Spacer()
                                        if !a.strokes.isEmpty {
                                            SignatureView(strokes: a.strokes, color: a.decision.color).frame(width: 56, height: 30)
                                        }
                                        Button { data.deleteApproval(a); Haptics.warning() } label: { Image(systemName: "trash").foregroundColor(AppColor.error) }
                                    }
                                    if a.id != data.approvals.prefix(6).last?.id { Rectangle().fill(AppColor.divider).frame(height: 1) }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Approval")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func approve() {
        let a = Approval(bedID: resolvedBedID, reviewer: reviewer, decision: decision, strokes: strokes, note: note)
        data.addApproval(a)
        Haptics.success(); toastMsg = "Bed \(decision.label.lowercased())"
        reviewer = ""; note = ""; strokes = []
    }

    private func addReminder() {
        let r = Reminder(type: reminderType, date: reminderDate, note: reminderType.detail, bedID: resolvedBedID)
        if data.notificationsEnabled {
            NotificationManager.shared.requestAuthorization { _ in }
        }
        data.addReminder(r)
        Haptics.success(); toastMsg = "Reminder set"
    }
}

// MARK: - Reminders list

struct RemindersScreen: View {
    @EnvironmentObject var data: AppData
    @ObservedObject private var notif = NotificationManager.shared

    @State private var type: ReminderType = .checkDrainage
    @State private var date = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "New reminder", subtitle: notif.authorized ? "Notifications on" : "Will ask permission", icon: "bell.badge.fill", accent: AppColor.secondary)
                            ChipPicker(title: "Type", items: ReminderType.allCases, selection: $type,
                                       label: { $0.label }, icon: { $0.icon }, accent: AppColor.secondary)
                            Text(type.detail).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                            DatePicker("Date", selection: $date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(CompactDatePickerStyle()).accentColor(AppColor.primary)
                            AppButton(title: "Schedule Reminder", icon: "bell.fill", kind: .primary) {
                                let r = Reminder(type: type, date: date, note: type.detail)
                                notif.requestAuthorization { _ in }
                                data.addReminder(r); Haptics.success(); toastMsg = "Reminder scheduled"
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    if data.reminders.isEmpty {
                        Card { EmptyStateView(icon: "bell.slash", title: "No reminders", message: "Schedule soil top-ups, timber treatment and drainage checks.") }
                            .padding(.horizontal, 16)
                    } else {
                        ForEach(data.reminders) { r in
                            Card {
                                HStack(spacing: 12) {
                                    IconBadge(icon: r.type.icon, color: r.enabled ? AppColor.secondary : AppColor.textInactive, size: 38)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(r.type.label).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading)
                                        Text(bbShortDateTime.string(from: r.date)).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                                    }
                                    Spacer()
                                    Toggle("", isOn: Binding(get: { r.enabled }, set: { _ in data.toggleReminder(r) }))
                                        .labelsHidden().toggleStyle(SwitchToggleStyle(tint: AppColor.primary))
                                    Button { data.deleteReminder(r); Haptics.warning() } label: { Image(systemName: "trash").foregroundColor(AppColor.error) }
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { notif.refreshStatus() }
    }
}

// MARK: - History

struct HistoryScreen: View {
    @EnvironmentObject var data: AppData
    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 12) {
                    if data.history.isEmpty {
                        Card { EmptyStateView(icon: "clock", title: "No activity yet", message: "Bed adds, soil fills, settling notes, approvals and reminders show up here.") }
                            .padding(.horizontal, 16)
                    } else {
                        ForEach(data.history) { event in
                            Card {
                                HStack(spacing: 12) {
                                    IconBadge(icon: event.kind.icon, color: event.kind.color, size: 38)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.title).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading)
                                        Text(event.detail).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                                        Text(event.date, formatter: bbShortDateTime).font(.system(size: 11, design: .rounded)).foregroundColor(AppColor.textInactive)
                                    }
                                    Spacer()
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
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }
}
