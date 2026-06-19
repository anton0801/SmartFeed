//
//  AlertsView.swift
//  SmartFeed
//

import SwiftUI

struct AlertsView: View {
    @EnvironmentObject var store: DataStore
    @State private var toast: String?

    private var resolved: [AlertItem] { store.alerts.filter { $0.isResolved }.prefix(10).map { $0 } }

    var body: some View {
        ScreenScaffold(title: "Alerts", subtitle: "Issues that need your attention") {
            if store.activeAlerts.isEmpty {
                FarmCard(background: AppColors.green.opacity(0.12)) {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.shield.fill").foregroundColor(AppColors.green).font(.system(size: 26))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("All clear").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                            Text("No active alerts right now.").font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                        }
                        Spacer()
                    }
                }
            } else {
                ForEach(store.activeAlerts) { alert in
                    FarmCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(alert.severity.color.opacity(0.18)).frame(width: 44, height: 44)
                                    Image(systemName: alert.severity.icon).foregroundColor(alert.severity.color).font(.system(size: 18, weight: .bold))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(alert.title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                                    Text(alert.message).font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                                }
                                Spacer()
                            }
                            HStack(spacing: 10) {
                                Button { store.resolveAlert(alert); toast = "Alert resolved" } label: {
                                    Label("Resolve", systemImage: "checkmark")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(AppColors.primaryButtonText)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.accent))
                                }.buttonStyle(.plain)
                                Button { store.snoozeAlert(alert); toast = "Snoozed 24h" } label: {
                                    Label("Snooze", systemImage: "clock")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(AppColors.secondaryButtonText)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.cardAlt))
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            if !resolved.isEmpty {
                SectionHeader(title: "Recently Resolved")
                ForEach(resolved) { alert in
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill").foregroundColor(AppColors.green)
                        Text(alert.title).font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                }
            }
        }
        .toast($toast)
    }
}
