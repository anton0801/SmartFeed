//
//  MainTabView.swift
//  SmartFeed
//
//  Custom themed tab bar hosting the primary sections, with a raised
//  center button for the feed calculator (the app's core feature).
//

import SwiftUI

enum AppTab: Int, CaseIterable {
    case dashboard, groups, calculator, recipes, more
    var title: String {
        switch self {
        case .dashboard: return "Home"
        case .groups: return "Groups"
        case .calculator: return "Calc"
        case .recipes: return "Recipes"
        case .more: return "More"
        }
    }
    var icon: String {
        switch self {
        case .dashboard: return "house.fill"
        case .groups: return "square.grid.2x2.fill"
        case .calculator: return "function"
        case .recipes: return "list.bullet.rectangle.fill"
        case .more: return "ellipsis.circle.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: AppTab = .dashboard

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .dashboard: NavigationView { DashboardView(switchTab: switchTab) }
                case .groups: NavigationView { BirdGroupsView() }
                case .calculator: NavigationView { CalculatorView() }
                case .recipes: NavigationView { RecipesView() }
                case .more: NavigationView { MoreHubView() }
                }
            }
            .navigationViewStyle(.stack)

            CustomTabBar(tab: $tab)
        }
        .ignoresSafeArea(.keyboard)
    }

    private func switchTab(_ t: AppTab) { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { tab = t } }
}

// MARK: - Tab bar

private struct CustomTabBar: View {
    @Binding var tab: AppTab
    @EnvironmentObject var theme: ThemeManager

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { item in
                if item == .calculator {
                    centerButton(item)
                } else {
                    tabButton(item)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 22)
        .background(
            AppColors.card
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: AppColors.softShadow, radius: 16, x: 0, y: -2)
                .ignoresSafeArea()
        )
    }

    private func tabButton(_ item: AppTab) -> some View {
        Button {
            theme.haptic()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { tab = item }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: item.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .scaleEffect(tab == item ? 1.12 : 1)
                Text(item.title)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
            }
            .foregroundColor(tab == item ? AppColors.accentActive : AppColors.textMuted)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func centerButton(_ item: AppTab) -> some View {
        Button {
            theme.haptic(.medium)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { tab = item }
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .fill(AppColors.feedGradient)
                        .frame(width: 58, height: 58)
                        .shadow(color: AppColors.yellowGlow, radius: tab == item ? 14 : 8, y: 4)
                    Image(systemName: "function")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppColors.brownDeep)
                }
                .offset(y: -14)
                Text("Calculator")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(tab == item ? AppColors.accentActive : AppColors.textMuted)
                    .offset(y: -12)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}
