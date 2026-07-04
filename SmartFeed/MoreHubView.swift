//
//  MoreHubView.swift
//  SmartFeed
//
//  Navigation hub for the secondary sections of the app.
//

import SwiftUI

private struct HubItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let color: Color
    let destination: AnyView
}

struct MoreHubView: View {
    @EnvironmentObject var store: DataStore

    private var sections: [(String, [HubItem])] {
        [
            ("Feeding", [
                HubItem(title: "Ingredients", icon: "leaf.circle.fill", color: AppColors.green, destination: AnyView(IngredientsView())),
                HubItem(title: "Stock", icon: "shippingbox.fill", color: AppColors.brownSoft, destination: AnyView(StockView())),
                HubItem(title: "Nutrition", icon: "chart.pie.fill", color: AppColors.accentActive, destination: AnyView(NutritionView())),
                HubItem(title: "Bird Types", icon: "pawprint.fill", color: AppColors.green, destination: AnyView(BirdTypesView()))
            ]),
            ("Care", [
                HubItem(title: "Calendar", icon: "calendar", color: AppColors.accentActive, destination: AnyView(CalendarView())),
                HubItem(title: "Tasks", icon: "checklist", color: AppColors.green, destination: AnyView(TasksView())),
                HubItem(title: "Alerts", icon: "exclamationmark.triangle.fill", color: AppColors.statusWarn, destination: AnyView(AlertsView())),
                HubItem(title: "Tips", icon: "lightbulb.fill", color: AppColors.accent, destination: AnyView(RecommendationsView())),
                HubItem(title: "Notes & Photos", icon: "note.text", color: AppColors.brownSoft, destination: AnyView(NotesView())),
                HubItem(title: "Coops", icon: "house.fill", color: AppColors.textSecondary, destination: AnyView(CoopsView()))
            ]),
            ("Insights", [
                HubItem(title: "Reports", icon: "chart.bar.doc.horizontal.fill", color: AppColors.accentActive, destination: AnyView(ReportsView())),
                HubItem(title: "Expenses", icon: "creditcard.fill", color: AppColors.chartSpend, destination: AnyView(ExpensesView())),
                HubItem(title: "History", icon: "clock.arrow.circlepath", color: AppColors.textSecondary, destination: AnyView(HistoryView()))
            ]),
            ("System", [
                HubItem(title: "Notifications", icon: "bell.badge.fill", color: AppColors.statusBad, destination: AnyView(NotificationsSettingsView())),
                HubItem(title: "Settings", icon: "gearshape.fill", color: AppColors.textSecondary, destination: AnyView(SettingsView()))
            ])
        ]
    }

    var body: some View {
        ScreenScaffold(title: "More", subtitle: "All tools for your flock") {
            ForEach(sections, id: \.0) { section in
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: section.0)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(section.1) { item in
                            NavigationLink(destination: item.destination) {
                                hubCard(item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func hubCard(_ item: HubItem) -> some View {
        FarmCard(padding: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(item.color.opacity(0.20)).frame(width: 44, height: 44)
                    Image(systemName: item.icon).foregroundColor(item.color).font(.system(size: 18, weight: .bold))
                }
                Text(item.title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
    }
}


struct ScreenView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false

    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                ScreenRig(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: .boothWake)) { _ in reload() }
    }

    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: BandKey.pushURL)
        let stored = UserDefaults.standard.string(forKey: BandKey.routeURL) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: BandKey.pushURL) }
    }

    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: BandKey.pushURL), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: BandKey.pushURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}
