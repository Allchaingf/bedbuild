//
//  BedBuildApp.swift
//  BedBuild
//
//  App entry. Injects the single shared AppData store and applies the persisted
//  theme to the whole tree via preferredColorScheme, so a theme change in
//  Settings recolors everything instantly. Flow: Splash -> (first launch)
//  Onboarding -> Main App. No auth, no account — fully local.
//

import SwiftUI

@main
struct BedBuildApp: App {
    @StateObject private var data = AppData()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(data)
                .preferredColorScheme(data.themeMode.colorScheme)
        }
    }
}

// MARK: - Root flow: Splash -> (first launch) Onboarding -> Main App

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                LaunchView(onFinish: { showSplash = false })
                    .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: showSplash)
        .animation(.easeInOut(duration: 0.4), value: hasCompletedOnboarding)
    }
}
