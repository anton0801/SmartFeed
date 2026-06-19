//
//  SmartFeedApp.swift
//  SmartFeed
//

import SwiftUI

@main
struct SmartFeedApp: App {
    @StateObject private var store = DataStore()
    @StateObject private var theme = ThemeManager()
    @StateObject private var notifications = NotificationManager.shared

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

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(theme)
                .environmentObject(notifications)
                .preferredColorScheme(theme.colorScheme)
                .tint(AppColors.accentActive)
                .onAppear { notifications.refreshAuthStatus() }
        }
    }
}
