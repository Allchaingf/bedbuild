import SwiftUI

// MARK: - Settings (pushed inside the Beds navigation stack)

struct SettingsScreen: View {
    @EnvironmentObject var data: AppData
    @ObservedObject private var notif = NotificationManager.shared

    @State private var showShare = false
    @State private var shareURL: URL?
    @State private var showClearConfirm = false
    @State private var currencyText = "$"
    @State private var toastMsg: String? = nil

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 16) {
                    // Appearance (live)
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Appearance", subtitle: "Applies instantly", icon: "paintbrush.fill")
                            HStack(spacing: 10) {
                                ForEach(ThemeMode.allCases) { mode in
                                    Button { Haptics.tap(); data.themeMode = mode } label: {
                                        VStack(spacing: 6) {
                                            Image(systemName: mode.icon).font(.system(size: 20))
                                            Text(mode.label).font(.system(size: 12, weight: .bold, design: .rounded))
                                        }
                                        .foregroundColor(data.themeMode == mode ? .white : AppColor.textBody)
                                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(data.themeMode == mode ? AppColor.primary : AppColor.backgroundAlt))
                                    }.buttonStyle(PlainButtonStyle())
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // Units & currency
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Units & currency", icon: "ruler")
                            ChipPicker(title: "Units", items: UnitSystem.allCases, selection: $data.unitSystem, label: { $0.label })
                            HStack {
                                FieldLabel("Currency symbol")
                                Spacer()
                                TextField("$", text: $currencyText)
                                    .multilineTextAlignment(.trailing).frame(width: 60)
                                    .foregroundColor(AppColor.textHeading)
                                    .onChange(of: currencyText) { nv in data.currency = nv.isEmpty ? "$" : String(nv.prefix(3)) }
                                    .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(AppColor.backgroundAlt))
                            }
                            AppSlider(title: "Soil bag size", value: $data.bagLiters, range: 20...100, step: 5, suffix: "L", accent: AppColor.volume)
                            AppSlider(title: "Settling buffer", value: $data.orderBufferPct, range: 0...30, step: 1, suffix: "%", accent: AppColor.secondary)
                        }
                    }
                    .padding(.horizontal, 16)

                    // Defaults
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "New-bed defaults", subtitle: "Used when you add a bed", icon: "square.stack.3d.up.fill", accent: AppColor.timber)
                            ChipPicker(title: "Material", items: BedMaterial.allCases, selection: $data.defaultMaterial,
                                       label: { $0.short }, icon: { $0.icon }, accent: AppColor.timber)
                            ChipPicker(title: "Soil mix", items: SoilMix.allCases, selection: $data.defaultSoilMix,
                                       label: { $0.label }, icon: { $0.icon }, accent: AppColor.bedGreen)
                        }
                    }
                    .padding(.horizontal, 16)

                    // Notifications
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Notifications", icon: "bell.fill", accent: AppColor.secondary)
                            AppToggleRow(title: "Enable reminders",
                                         subtitle: notif.authorized ? "Authorized" : "Will request permission",
                                         icon: "bell.badge", isOn: Binding(
                                            get: { data.notificationsEnabled },
                                            set: { on in
                                                data.notificationsEnabled = on
                                                if on {
                                                    notif.requestAuthorization { granted in
                                                        if granted { for r in data.reminders where r.enabled { notif.schedule(r) } }
                                                    }
                                                } else { notif.cancelAll() }
                                            }), accent: AppColor.secondary)
                            NavigationLink(destination: RemindersScreen()) {
                                HStack {
                                    Text("Manage reminders").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColor.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(AppColor.textInactive)
                                }
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)

                    // Data
                    Card {
                        VStack(spacing: 10) {
                            SectionHeader(title: "Data", icon: "externaldrive.fill")
                            AppButton(title: "Backup / Export JSON", icon: "square.and.arrow.up", kind: .secondary) { exportJSON() }
                            AppButton(title: "Load Sample Garden", icon: "wand.and.stars", kind: .secondary) {
                                data.loadSampleData(); Haptics.success(); toastMsg = "Sample loaded"
                            }
                            AppButton(title: "Clear All Data", icon: "trash", kind: .danger) { showClearConfirm = true }
                        }
                    }
                    .padding(.horizontal, 16)

                    DisclaimerCard().padding(.horizontal, 16)
                    Color.clear.frame(height: 90)
                }
                .padding(.top, 8)
            }
            .toast($toastMsg)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { currencyText = data.currency; notif.refreshStatus() }
        .sheet(isPresented: $showShare) { if let url = shareURL { ShareSheet(items: [url]) } }
        .alert(isPresented: $showClearConfirm) {
            Alert(title: Text("Clear all data?"),
                  message: Text("This deletes every bed, photo, layout and reminder. This cannot be undone."),
                  primaryButton: .destructive(Text("Clear")) { data.resetAll(); Haptics.warning() },
                  secondaryButton: .cancel())
        }
    }

    private func exportJSON() {
        let json = data.exportJSONString()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BedBuild-Backup.json")
        do {
            try json.data(using: .utf8)?.write(to: url, options: .atomic)
            shareURL = url; showShare = true; Haptics.success()
        } catch { }
    }
}
