//
//  RootView.swift
//  SmartFeed
//
//  Flow controller: Splash -> (first launch) Onboarding -> Main App.
//  No auth, welcome or profile gates anywhere.
//

import SwiftUI

struct RootView: View {
    
    @StateObject private var store = DataStore()
    @StateObject private var theme = ThemeManager()
    @StateObject private var notifications = NotificationManager.shared
    
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showSplash = true
    
    
    init() { Self.configureNavigationBar() }

    static func configureNavigationBar() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        let brown = UIColor.dynamic(light: "#78350F", dark: "#FBE9CC")
        appearance.largeTitleTextAttributes = [
            .foregroundColor: brown,
            .font: UIFont.systemFont(ofSize: 30, weight: .heavy)
        ]
        appearance.titleTextAttributes = [
            .foregroundColor: brown,
            .font: UIFont.systemFont(ofSize: 17, weight: .bold)
        ]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().tintColor = UIColor(hex: "#B45309")
    }

    var body: some View {
        ZStack {
            if !hasCompletedOnboarding {
                OnboardingView {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        hasCompletedOnboarding = true
                    }
                }
                .transition(.asymmetric(
                    insertion: .opacity,
                    removal: .move(edge: .leading).combined(with: .opacity)))
            } else {
                MainTabView()
                    .transition(.scale(scale: 1.05).combined(with: .opacity))
            }
        }
        .environmentObject(store)
        .environmentObject(theme)
        .environmentObject(notifications)
        .preferredColorScheme(theme.colorScheme)
        .tint(AppColors.accentActive)
        .onAppear {
            notifications.refreshAuthStatus()
        }
    }
}
