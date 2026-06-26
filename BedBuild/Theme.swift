//
//  Theme.swift
//  BedBuild
//
//  Design system: light blue-white construction palette, blue dominant,
//  orange action buttons, yellow secondary, warm timber + earthy soil accents.
//  Color.adaptive(light:dark:) gives a readable dark companion; the root applies
//  preferredColorScheme so a Settings theme change recolors the whole tree
//  instantly. iOS 14 compatible throughout (no Material / Canvas / Gauge / .tint).
//

import SwiftUI

// MARK: - Hex helpers

extension UIColor {
    convenience init(hexString: String) {
        var hex = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&value)
        let r, g, b, a: CGFloat
        switch hex.count {
        case 8:
            r = CGFloat((value & 0xFF00_0000) >> 24) / 255
            g = CGFloat((value & 0x00FF_0000) >> 16) / 255
            b = CGFloat((value & 0x0000_FF00) >> 8) / 255
            a = CGFloat(value & 0x0000_00FF) / 255
        default:
            r = CGFloat((value & 0xFF0000) >> 16) / 255
            g = CGFloat((value & 0x00FF00) >> 8) / 255
            b = CGFloat(value & 0x0000FF) / 255
            a = 1.0
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }

    static func adaptive(light: String, dark: String) -> UIColor {
        let l = UIColor(hexString: light)
        let d = UIColor(hexString: dark)
        return UIColor { trait in trait.userInterfaceStyle == .dark ? d : l }
    }
}

extension Color {
    init(hex: String) { self.init(UIColor(hexString: hex)) }
    static func adaptive(light: String, dark: String) -> Color {
        Color(UIColor.adaptive(light: light, dark: dark))
    }
}

// MARK: - Palette
//
// Light is the brand identity (bright blue-white build studio). The dark
// companion keeps the same blue dominance with deepened backgrounds.

enum AppColor {
    // Backgrounds
    static let background     = Color.adaptive(light: "#F3F8FD", dark: "#0E1828")
    static let backgroundAlt  = Color.adaptive(light: "#E7F0FB", dark: "#14233A")
    static let backgroundDeep = Color.adaptive(light: "#DAE8F6", dark: "#0A1320")

    // Cards
    static let card      = Color.adaptive(light: "#FFFFFF", dark: "#172741")
    static let cardHover = Color.adaptive(light: "#F4F9FE", dark: "#1F3253")
    static let border    = Color.adaptive(light: "#C9DCEF", dark: "#2C4063")
    static let divider   = Color.adaptive(light: "#E2ECF7", dark: "#23344F")

    // Primary blue
    static let primary       = Color.adaptive(light: "#1F6FE0", dark: "#3E89F2")
    static let primaryActive = Color.adaptive(light: "#1557BC", dark: "#2A6FD6")
    static let primaryGlow   = Color.adaptive(light: "#5C9BF0", dark: "#7FB2F7")

    // Action orange (main CTA)
    static let action       = Color.adaptive(light: "#F77A1E", dark: "#FF9A4D")
    static let actionActive = Color.adaptive(light: "#E0650C", dark: "#F77A1E")
    static let actionGlow   = Color.adaptive(light: "#FF9A4D", dark: "#FFB877")

    // Secondary yellow
    static let secondary     = Color.adaptive(light: "#F6BE24", dark: "#FFD862")
    static let secondaryGlow = Color.adaptive(light: "#FFD862", dark: "#FFE694")

    // Domain accents
    static let timber  = Color.adaptive(light: "#C8862F", dark: "#D89A48")   // wood box
    static let soil    = Color.adaptive(light: "#7A5230", dark: "#9A6B41")   // earth fill
    static let board   = Color.adaptive(light: "#1F6FE0", dark: "#3E89F2")   // boards (blue)
    static let path    = Color.adaptive(light: "#8AA0BE", dark: "#9FB4D0")   // walkways
    static let volume  = Color.adaptive(light: "#F77A1E", dark: "#FF9A4D")   // cubic fill
    static let bedGreen = Color.adaptive(light: "#2FA85A", dark: "#46C079")  // planted bed

    // Statuses
    static let ok         = Color.adaptive(light: "#2FA85A", dark: "#46C079")
    static let inProgress = Color.adaptive(light: "#1F6FE0", dark: "#3E89F2")
    static let warn       = Color.adaptive(light: "#D99A0A", dark: "#F6BE24")
    static let error      = Color.adaptive(light: "#EF4444", dark: "#F87171")

    // Chart
    static let chartBg   = Color.adaptive(light: "#E6EFFA", dark: "#0A1320")

    // Text
    static let textHeading   = Color.adaptive(light: "#102A4A", dark: "#EAF2FC")
    static let textBody      = Color.adaptive(light: "#14315C", dark: "#D4E2F4")
    static let textSecondary = Color.adaptive(light: "#44587A", dark: "#A4B8D6")
    static let textInactive  = Color.adaptive(light: "#8AA0BE", dark: "#647A9C")

    // On-button text
    static let onPrimary   = Color.white
    static let onAction    = Color.adaptive(light: "#0E2440", dark: "#0E2440")
    static let onSecondary = Color.adaptive(light: "#1A2E12", dark: "#1A2E12")

    // Effects
    static let blueGlow   = Color(hex: "#1F6FE0").opacity(0.18)
    static let orangeGlow = Color(hex: "#F77A1E").opacity(0.26)
    static let shadow     = Color.adaptive(light: "#14315C", dark: "#000000").opacity(0.10)
}

// MARK: - Gradients

enum AppGradient {
    static let primary = LinearGradient(
        gradient: Gradient(colors: [AppColor.primary, AppColor.primaryActive]),
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let action = LinearGradient(
        gradient: Gradient(colors: [AppColor.actionGlow, AppColor.action]),
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let timber = LinearGradient(
        gradient: Gradient(colors: [Color(hex: "#D89A48"), Color(hex: "#C8862F"), Color(hex: "#A86E22")]),
        startPoint: .top, endPoint: .bottom)

    static let soil = LinearGradient(
        gradient: Gradient(colors: [Color(hex: "#8A5F38"), Color(hex: "#7A5230"), Color(hex: "#5E3E24")]),
        startPoint: .top, endPoint: .bottom)

    static let volume = LinearGradient(
        gradient: Gradient(colors: [AppColor.actionGlow, AppColor.volume]),
        startPoint: .bottom, endPoint: .top)

    static let readiness = LinearGradient(
        gradient: Gradient(colors: [AppColor.warn, AppColor.primary, AppColor.ok]),
        startPoint: .leading, endPoint: .trailing)

    static let appBackground = LinearGradient(
        gradient: Gradient(colors: [AppColor.background, AppColor.backgroundAlt]),
        startPoint: .top, endPoint: .bottom)

    static let splash = LinearGradient(
        gradient: Gradient(colors: [
            Color.adaptive(light: "#F3F8FD", dark: "#0E1828"),
            Color.adaptive(light: "#E7F0FB", dark: "#14233A"),
            Color.adaptive(light: "#DAE8F6", dark: "#0A1320")
        ]),
        startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - Typography

enum AppFont {
    static func heading(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func body(_ size: CGFloat) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func mono(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .monospaced) }

    static let largeTitle   = Font.system(size: 30, weight: .heavy, design: .rounded)
    static let sectionTitle = Font.system(size: 20, weight: .bold, design: .rounded)
    static let cardTitle    = Font.system(size: 17, weight: .bold, design: .rounded)
    static let value        = Font.system(size: 15, weight: .semibold, design: .rounded)
    static let caption      = Font.system(size: 12, weight: .medium, design: .rounded)
}

// MARK: - Theme mode

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
