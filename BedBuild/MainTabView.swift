import SwiftUI

// MARK: - Custom tab bar (Beds • Material • Soil • Layout • Reports)

enum AppTab: Int, CaseIterable {
    case beds, material, soil, layout, reports
    var title: String {
        switch self {
        case .beds: return "Beds"
        case .material: return "Material"
        case .soil: return "Soil"
        case .layout: return "Layout"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .beds: return "square.grid.2x2.fill"
        case .material: return "rectangle.split.3x1.fill"
        case .soil: return "square.fill.on.square.fill"
        case .layout: return "square.grid.3x3.fill"
        case .reports: return "doc.text.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: AppTab = .beds

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .beds: BedsTabView()
                case .material: MaterialTabView()
                case .soil: SoilTabView()
                case .layout: LayoutTabView()
                case .reports: ReportsTabView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(tab: $tab)
        }
    }
}

private struct CustomTabBar: View {
    @Binding var tab: AppTab

    var body: some View {
        HStack {
            ForEach(AppTab.allCases, id: \.rawValue) { t in
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { tab = t }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon).font(.system(size: 17, weight: .semibold))
                        Text(t.title).font(.system(size: 10, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(tab == t ? AppColor.primary : AppColor.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(tab == t ? AppColor.primary.opacity(0.14) : Color.clear))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            AppColor.card
                .overlay(Rectangle().fill(AppColor.divider).frame(height: 1), alignment: .top)
                .edgesIgnoringSafeArea(.bottom))
    }
}

// MARK: - Tab containers (each wraps a StackNavigationView)

struct BedsTabView: View {
    var body: some View {
        NavigationView { BedsHubScreen() }.navigationViewStyle(StackNavigationViewStyle())
    }
}
struct MaterialTabView: View {
    var body: some View {
        NavigationView { MaterialHubScreen() }.navigationViewStyle(StackNavigationViewStyle())
    }
}
struct SoilTabView: View {
    var body: some View {
        NavigationView { SoilHubScreen() }.navigationViewStyle(StackNavigationViewStyle())
    }
}
struct LayoutTabView: View {
    var body: some View {
        NavigationView { LayoutHubScreen() }.navigationViewStyle(StackNavigationViewStyle())
    }
}
struct ReportsTabView: View {
    var body: some View {
        NavigationView { ReportsHubScreen() }.navigationViewStyle(StackNavigationViewStyle())
    }
}
