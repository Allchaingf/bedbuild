//
//  Components.swift
//  BedBuild
//
//  Reusable UI component library + UIKit bridges (image picker, share sheet,
//  PDF report builder), the on-disk photo store, a finger-signature pad, and the
//  raised-bed box / soil-layer preview drawings. iOS 14 compatible: no Material,
//  no Canvas / Gauge, no .tint.
//

import SwiftUI
import UIKit

// MARK: - Buttons

enum AppButtonKind {
    case primary, action, secondary, ghost, danger
    var bg: Color {
        switch self {
        case .primary: return AppColor.primary
        case .action: return AppColor.action
        case .secondary: return AppColor.secondary
        case .ghost: return AppColor.card
        case .danger: return AppColor.error
        }
    }
    var fg: Color {
        switch self {
        case .primary: return AppColor.onPrimary
        case .action: return AppColor.onAction
        case .secondary: return AppColor.onSecondary
        case .ghost: return AppColor.primary
        case .danger: return Color.white
        }
    }
    var bordered: Bool { self == .ghost }
}

struct AppButton: View {
    let title: String
    var icon: String? = nil
    var kind: AppButtonKind = .primary
    var fill: Bool = true
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 9) {
                if let icon = icon {
                    Image(systemName: icon).font(.system(size: 15, weight: .bold))
                }
                Text(title).font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .foregroundColor(kind.fg)
            .frame(maxWidth: fill ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, fill ? 8 : 20)
            .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(kind.bg))
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(kind.bordered ? AppColor.border : Color.clear, lineWidth: 1.2))
            .shadow(color: kind.bg.opacity(kind.bordered ? 0 : 0.28), radius: 9, x: 0, y: 5)
            .scaleEffect(pressed ? 0.96 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = true } }
                .onEnded { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = false } })
    }
}

// MARK: - Card

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    var accent: Color? = nil
    let content: Content
    init(padding: CGFloat = 16, accent: Color? = nil, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.accent = accent
        self.content = content()
    }
    var body: some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AppColor.card))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(accent ?? AppColor.border, lineWidth: accent == nil ? 1 : 1.4))
            .shadow(color: AppColor.shadow, radius: 12, x: 0, y: 6)
    }
}

// MARK: - Section header / badge

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var accent: Color = AppColor.primary

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon { IconBadge(icon: icon, color: accent) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.sectionTitle).foregroundColor(AppColor.textHeading)
                if let subtitle = subtitle {
                    Text(subtitle).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct IconBadge: View {
    let icon: String
    var color: Color = AppColor.primary
    var size: CGFloat = 38
    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.45, weight: .bold))
            .foregroundColor(color)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous).fill(color.opacity(0.16)))
    }
}

// MARK: - Inputs

struct AppTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(title)
            HStack(spacing: 9) {
                if let icon = icon {
                    Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(AppColor.textSecondary)
                }
                TextField(placeholder, text: $text).font(AppFont.value).foregroundColor(AppColor.textBody)
            }
            .fieldBox()
        }
    }
}

struct NumberField: View {
    let title: String
    @Binding var value: Double
    var suffix: String = ""
    var icon: String? = nil

    @State private var text: String = ""
    @State private var editing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(title)
            HStack(spacing: 9) {
                if let icon = icon {
                    Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(AppColor.textSecondary)
                }
                TextField("0", text: $text, onEditingChanged: { e in
                    editing = e
                    if !e { commit() }
                })
                .keyboardType(.decimalPad)
                .font(AppFont.value)
                .foregroundColor(AppColor.textBody)
                if !suffix.isEmpty {
                    Text(suffix).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                }
            }
            .fieldBox()
        }
        .onAppear { text = Self.format(value) }
        .onChange(of: value) { nv in if !editing { text = Self.format(nv) } }
        .onChange(of: text) { _ in if editing { commit() } }
    }

    private func commit() {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        if let d = Double(cleaned) { value = d } else if cleaned.isEmpty { value = 0 }
    }
    static func format(_ v: Double) -> String {
        if v == v.rounded() { return String(Int(v)) }
        return String(format: "%.1f", v)
    }
}

struct FieldLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .heavy, design: .rounded))
            .foregroundColor(AppColor.textSecondary)
            .tracking(0.6)
    }
}

extension View {
    func fieldBox() -> some View {
        self
            .padding(.horizontal, 13)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppColor.backgroundAlt))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppColor.border, lineWidth: 1))
    }
}

// MARK: - Chips

struct ChipPicker<T: Identifiable & Hashable>: View {
    let title: String?
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil
    var accent: Color = AppColor.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title = title { FieldLabel(title) }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(items) { item in chip(item) }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func chip(_ item: T) -> some View {
        let isSel = item == selection
        return Button(action: {
            Haptics.tap()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = item }
        }) {
            HStack(spacing: 6) {
                if let icon = icon {
                    Image(systemName: icon(item)).font(.system(size: 13, weight: .bold))
                }
                Text(label(item)).font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundColor(isSel ? .white : AppColor.textBody)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(isSel ? accent : AppColor.backgroundAlt))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(isSel ? accent : AppColor.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Toggle / slider / counter rows

struct AppToggleRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    @Binding var isOn: Bool
    var accent: Color = AppColor.primary

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon { IconBadge(icon: icon, color: accent, size: 34) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading)
                if let subtitle = subtitle {
                    Text(subtitle).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(SwitchToggleStyle(tint: accent))
        }
    }
}

struct AppSlider: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var suffix: String = ""
    var accent: Color = AppColor.primary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                FieldLabel(title)
                Spacer()
                Text(NumberField.format(value) + (suffix.isEmpty ? "" : " \(suffix)"))
                    .font(AppFont.value).foregroundColor(accent)
            }
            Slider(value: $value, in: range, step: step).accentColor(accent)
        }
    }
}

struct CounterRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    @Binding var value: Int
    var range: ClosedRange<Int>
    var accent: Color = AppColor.primary

    var body: some View {
        Stepper(value: $value, in: range) {
            HStack(spacing: 12) {
                if let icon = icon { IconBadge(icon: icon, color: accent, size: 34) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(AppFont.cardTitle).foregroundColor(AppColor.textHeading)
                    if let subtitle = subtitle {
                        Text(subtitle).font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                    }
                }
                Spacer()
                Text("\(value)").font(.system(size: 18, weight: .heavy, design: .rounded)).foregroundColor(accent)
            }
        }
    }
}

// MARK: - Value rows / pills / banners

struct ValueRow: View {
    let label: String
    let value: String
    var color: Color = AppColor.textBody
    var strong: Bool = false
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: strong ? 15 : 14, weight: strong ? .heavy : .semibold, design: .rounded))
                .foregroundColor(strong ? AppColor.textHeading : AppColor.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: strong ? 16 : 14, weight: .heavy, design: .rounded))
                .foregroundColor(color)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct StatPill: View {
    let title: String
    let value: String
    var color: Color = AppColor.primary
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                if let icon = icon {
                    Image(systemName: icon).font(.system(size: 11, weight: .bold)).foregroundColor(color)
                }
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColor.textSecondary).tracking(0.4)
            }
            Text(value)
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundColor(color).minimumScaleFactor(0.6).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(color.opacity(0.12)))
    }
}

struct WarnBanner: View {
    let text: String
    var color: Color = AppColor.warn
    var icon: String = "exclamationmark.triangle.fill"
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundColor(color)
            Text(text).font(AppFont.body(13)).foregroundColor(AppColor.textBody)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(color.opacity(0.12)))
    }
}

struct InfoNote: View {
    let text: String
    var icon: String = "info.circle.fill"
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundColor(AppColor.textInactive)
            Text(text).font(.system(size: 11, weight: .medium, design: .rounded)).foregroundColor(AppColor.textInactive)
        }
        .padding(.top, 2)
    }
}

// MARK: - Readiness bar

struct ReadinessBar: View {
    var percent: Double            // 0...100
    var label: String = "Garden readiness"

    private var fraction: CGFloat { CGFloat(min(1, max(0.02, percent / 100))) }
    private var color: Color {
        switch percent {
        case ..<34: return AppColor.warn
        case ..<70: return AppColor.primary
        default: return AppColor.ok
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(label.uppercased())
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColor.textSecondary).tracking(0.5)
                Spacer()
                Text("\(Int(percent.rounded()))%")
                    .font(.system(size: 17, weight: .heavy, design: .monospaced)).foregroundColor(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColor.backgroundDeep)
                    Capsule()
                        .fill(AppGradient.readiness)
                        .frame(width: geo.size.width)
                        .mask(HStack(spacing: 0) {
                            Capsule().frame(width: geo.size.width * fraction)
                            Spacer(minLength: 0)
                        })
                }
            }
            .frame(height: 16)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: fraction)
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 44, weight: .regular)).foregroundColor(AppColor.primaryGlow)
            Text(title).font(AppFont.sectionTitle).foregroundColor(AppColor.textHeading)
            Text(message).font(AppFont.body(14)).foregroundColor(AppColor.textSecondary).multilineTextAlignment(.center)
            if let actionTitle = actionTitle, let action = action {
                AppButton(title: actionTitle, icon: "plus", kind: .action, fill: false, action: action).padding(.top, 4)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Screen background

struct ScreenBackground: View {
    var body: some View {
        AppGradient.appBackground.edgesIgnoringSafeArea(.all)
    }
}

// MARK: - Raised-bed box preview (isometric, soil fill + boards)

struct BedBoxPreview: View {
    var materialColor: Color
    var fillFraction: Double         // 0...1 of board height filled with soil
    var soilColor: Color = AppColor.soil
    var height: CGFloat = 150

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let pad: CGFloat = 26
            let depth: CGFloat = h * 0.16          // iso depth offset
            let topY = h * 0.28
            let botY = h * 0.84
            let leftX = pad
            let rightX = w - pad

            // Front rectangle of the box
            let frontTop = topY + depth
            let f = max(0, min(1, fillFraction))
            let soilTopY = botY - CGFloat(f) * (botY - frontTop)

            ZStack {
                // back top rim (iso)
                Path { p in
                    p.move(to: CGPoint(x: leftX + depth, y: topY))
                    p.addLine(to: CGPoint(x: rightX + depth, y: topY))
                    p.addLine(to: CGPoint(x: rightX, y: frontTop))
                    p.addLine(to: CGPoint(x: leftX, y: frontTop))
                    p.closeSubpath()
                }
                .fill(soilColor.opacity(0.25))

                // soil fill (front face portion)
                Path { p in
                    p.move(to: CGPoint(x: leftX, y: soilTopY))
                    p.addLine(to: CGPoint(x: rightX, y: soilTopY))
                    p.addLine(to: CGPoint(x: rightX, y: botY))
                    p.addLine(to: CGPoint(x: leftX, y: botY))
                    p.closeSubpath()
                }
                .fill(AppGradient.soil)

                // soil surface highlight
                Path { p in
                    p.move(to: CGPoint(x: leftX, y: soilTopY))
                    p.addLine(to: CGPoint(x: rightX, y: soilTopY))
                    p.addLine(to: CGPoint(x: rightX + depth * 0.6, y: soilTopY - depth * 0.5))
                    p.addLine(to: CGPoint(x: leftX + depth * 0.6, y: soilTopY - depth * 0.5))
                    p.closeSubpath()
                }
                .fill(soilColor.opacity(0.55))

                // right side board (iso)
                Path { p in
                    p.move(to: CGPoint(x: rightX, y: frontTop))
                    p.addLine(to: CGPoint(x: rightX + depth, y: topY))
                    p.addLine(to: CGPoint(x: rightX + depth, y: botY - depth * 0.0))
                    p.addLine(to: CGPoint(x: rightX, y: botY))
                    p.closeSubpath()
                }
                .fill(materialColor.opacity(0.85))

                // front board frame (timber)
                Path { p in
                    p.move(to: CGPoint(x: leftX, y: frontTop))
                    p.addLine(to: CGPoint(x: rightX, y: frontTop))
                    p.addLine(to: CGPoint(x: rightX, y: botY))
                    p.addLine(to: CGPoint(x: leftX, y: botY))
                    p.closeSubpath()
                }
                .stroke(materialColor, lineWidth: 7)

                // board plank lines on the front
                ForEach(1..<3) { i in
                    Path { p in
                        let y = frontTop + (botY - frontTop) * CGFloat(i) / 3
                        p.move(to: CGPoint(x: leftX, y: y))
                        p.addLine(to: CGPoint(x: rightX, y: y))
                    }
                    .stroke(materialColor.opacity(0.4), lineWidth: 1.5)
                }
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: fillFraction)
    }
}

// MARK: - Soil mix layer preview

struct SoilLayerPreview: View {
    let mix: SoilMix
    var height: CGFloat = 90
    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 2) {
                ForEach(Array(mix.components.enumerated()), id: \.offset) { _, comp in
                    Rectangle()
                        .fill(comp.2)
                        .frame(height: max(8, geo.size.height * CGFloat(comp.1)))
                        .overlay(
                            Text(comp.0).font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(.white.opacity(0.92))
                                .padding(.leading, 8),
                            alignment: .leading)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppColor.border, lineWidth: 1))
        }
        .frame(height: height)
    }
}

// MARK: - Haptics

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

// MARK: - Photo store (disk persistence under Documents)

enum PhotoStore {
    private static var dir: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("photos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: d.path) {
            try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        }
        return d
    }

    static func save(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.7) else { return nil }
        let name = UUID().uuidString + ".jpg"
        let url = dir.appendingPathComponent(name)
        do { try data.write(to: url, options: .atomic); return name }
        catch { return nil }
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name = name else { return nil }
        guard let data = try? Data(contentsOf: dir.appendingPathComponent(name)) else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ name: String?) {
        guard let name = name else { return }
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
    }
}

struct PhotoThumb: View {
    let file: String?
    var height: CGFloat = 140
    var cornerRadius: CGFloat = 12

    var body: some View {
        ZStack {
            if let img = PhotoStore.load(file) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(maxWidth: .infinity).frame(height: height).clipped()
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppColor.backgroundAlt)
                    .frame(height: height)
                    .overlay(VStack(spacing: 6) {
                        Image(systemName: "photo").font(.system(size: 30, weight: .regular)).foregroundColor(AppColor.primaryGlow)
                        Text("No photo").font(AppFont.caption).foregroundColor(AppColor.textSecondary)
                    })
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).stroke(AppColor.border, lineWidth: 1))
    }
}

// MARK: - Image picker bridge (UIImagePickerController, supports camera)

struct ImagePicker: UIViewControllerRepresentable {
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    var onPicked: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(sourceType) ? sourceType : .photoLibrary
        picker.allowsEditing = false
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPicked(image) }
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Share sheet bridge

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Finger signature pad (captures strokes for acceptance sign-off)

struct SignaturePad: View {
    @Binding var strokes: [[SPoint]]
    @State private var current: [SPoint] = []

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppColor.card)
                RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppColor.border, lineWidth: 1)

                // baseline
                Path { p in
                    p.move(to: CGPoint(x: 16, y: h * 0.78))
                    p.addLine(to: CGPoint(x: w - 16, y: h * 0.78))
                }
                .stroke(AppColor.border, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                ForEach(0..<strokes.count, id: \.self) { i in
                    strokePath(strokes[i], w: w, h: h)
                        .stroke(AppColor.textHeading, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                strokePath(current, w: w, h: h)
                    .stroke(AppColor.primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                if strokes.isEmpty && current.isEmpty {
                    Text("Sign here").font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColor.textInactive)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        current.append(SPoint(x: Double(v.location.x / max(1, w)),
                                              y: Double(v.location.y / max(1, h))))
                    }
                    .onEnded { _ in
                        if current.count > 1 { strokes.append(current) }
                        current = []
                    })
        }
        .frame(height: 150)
    }

    private func strokePath(_ pts: [SPoint], w: CGFloat, h: CGFloat) -> Path {
        Path { p in
            guard let first = pts.first else { return }
            p.move(to: CGPoint(x: CGFloat(first.x) * w, y: CGFloat(first.y) * h))
            for pt in pts.dropFirst() {
                p.addLine(to: CGPoint(x: CGFloat(pt.x) * w, y: CGFloat(pt.y) * h))
            }
        }
    }
}

/// Static render of stored signature strokes (read-only, e.g. in Reports).
struct SignatureView: View {
    let strokes: [[SPoint]]
    var color: Color = AppColor.textHeading
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ForEach(0..<strokes.count, id: \.self) { i in
                Path { p in
                    let pts = strokes[i]
                    guard let first = pts.first else { return }
                    p.move(to: CGPoint(x: CGFloat(first.x) * w, y: CGFloat(first.y) * h))
                    for pt in pts.dropFirst() {
                        p.addLine(to: CGPoint(x: CGFloat(pt.x) * w, y: CGFloat(pt.y) * h))
                    }
                }
                .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

// MARK: - PDF report builder

enum PDFReportBuilder {

    struct Section {
        var title: String
        var rows: [(String, String)]
    }

    static func makeReport(title: String, subtitle: String,
                           sections: [Section], images: [UIImage]) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BedBuild-Report.pdf")

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = 48
                let left: CGFloat = 44
                let contentW = pageW - left * 2

                draw(title, font: .systemFont(ofSize: 26, weight: .heavy),
                     color: UIColor(hexString: "#102A4A"), x: left, y: &y, width: contentW)
                draw(subtitle, font: .systemFont(ofSize: 13, weight: .medium),
                     color: UIColor(hexString: "#44587A"), x: left, y: &y, width: contentW)
                y += 8
                drawRule(x: left, y: y, width: contentW); y += 14

                for section in sections {
                    if y > pageH - 120 { ctx.beginPage(); y = 48 }
                    draw(section.title, font: .systemFont(ofSize: 16, weight: .bold),
                         color: UIColor(hexString: "#1F6FE0"), x: left, y: &y, width: contentW)
                    y += 2
                    for row in section.rows {
                        if y > pageH - 60 { ctx.beginPage(); y = 48 }
                        let key = NSAttributedString(string: row.0, attributes: [
                            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
                            .foregroundColor: UIColor(hexString: "#44587A")])
                        let val = NSAttributedString(string: row.1, attributes: [
                            .font: UIFont.systemFont(ofSize: 12, weight: .bold),
                            .foregroundColor: UIColor(hexString: "#14315C")])
                        key.draw(at: CGPoint(x: left, y: y))
                        val.draw(at: CGPoint(x: left + 250, y: y))
                        y += 20
                    }
                    y += 12
                }

                if !images.isEmpty {
                    if y > pageH - 200 { ctx.beginPage(); y = 48 }
                    draw("Photos", font: .systemFont(ofSize: 16, weight: .bold),
                         color: UIColor(hexString: "#1F6FE0"), x: left, y: &y, width: contentW)
                    y += 6
                    var x = left
                    let thumbW: CGFloat = (contentW - 16) / 2
                    let thumbH: CGFloat = thumbW * 0.7
                    for img in images.prefix(8) {
                        if y > pageH - thumbH - 40 { ctx.beginPage(); y = 48; x = left }
                        img.draw(in: CGRect(x: x, y: y, width: thumbW, height: thumbH))
                        if x == left { x = left + thumbW + 16 } else { x = left; y += thumbH + 12 }
                    }
                    if x != left { y += thumbH + 12 }
                }

                if y > pageH - 90 { ctx.beginPage(); y = 48 }
                drawRule(x: left, y: y, width: contentW); y += 12
                draw("Generated locally by Bed Build — raised-bed planner. Quantities are estimates; confirm before purchase.",
                     font: .italicSystemFont(ofSize: 10),
                     color: UIColor(hexString: "#8AA0BE"), x: left, y: &y, width: contentW)
            }
            return url
        } catch {
            return nil
        }
    }

    private static func draw(_ text: String, font: UIFont, color: UIColor,
                             x: CGFloat, y: inout CGFloat, width: CGFloat) {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: style]
        let attr = NSAttributedString(string: text, attributes: attrs)
        let rect = attr.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                     options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        attr.draw(with: CGRect(x: x, y: y, width: width, height: ceil(rect.height)),
                  options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        y += ceil(rect.height) + 4
    }

    private static func drawRule(x: CGFloat, y: CGFloat, width: CGFloat) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: x, y: y))
        path.addLine(to: CGPoint(x: x + width, y: y))
        UIColor(hexString: "#C9DCEF").setStroke()
        path.lineWidth = 1
        path.stroke()
    }
}
