//
//  AlertsView.swift
//  SmartFeed
//

import SwiftUI
import Combine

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


final class Mixer {

    private var copy: [AnyHashable: Any] = [:]
    private var wires: [AnyHashable: Any] = [:]
    private var epoch = 0

    func takeCopy(_ data: [AnyHashable: Any]) {
        copy = data
        arm()
        if !wires.isEmpty { cut() }
    }

    func takeWires(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: BandKey.primed) else { return }
        wires = data
        NotificationCenter.default.post(
            name: .wiresIn,
            object: nil,
            userInfo: ["deeplinksData": data]
        )
        epoch += 1
        if !copy.isEmpty { cut() }
    }

    private func arm() {
        epoch += 1
        let mine = epoch
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            guard let self = self, self.epoch == mine else { return }
            self.cut()
        }
    }

    private func cut() {
        epoch += 1

        var merged = copy
        for (key, value) in wires {
            let tag = "deep_\(key)"
            if merged[tag] == nil { merged[tag] = value }
        }

        NotificationCenter.default.post(
            name: .copyIn,
            object: nil,
            userInfo: ["conversionData": merged]
        )
    }
}
