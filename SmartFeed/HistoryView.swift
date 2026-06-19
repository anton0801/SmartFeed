//
//  HistoryView.swift
//  SmartFeed
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: DataStore
    @State private var filter: HistoryAction?

    private var filtered: [HistoryEntry] {
        store.history.filter { filter == nil || $0.action == filter }
    }

    var body: some View {
        ScreenScaffold(title: "History", subtitle: "\(store.history.count) recorded actions") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectChip(title: "All", isSelected: filter == nil) { filter = nil }
                    ForEach([HistoryAction.created, .updated, .completed, .deleted], id: \.rawValue) { a in
                        SelectChip(title: a.rawValue.capitalized, isSelected: filter == a) { filter = (filter == a) ? nil : a }
                    }
                }
            }
            if filtered.isEmpty {
                EmptyStateView(icon: "clock.arrow.circlepath", title: "No history",
                               message: "Actions you take in the app will appear here.")
            } else {
                ForEach(filtered) { entry in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(entry.action.color.opacity(0.18)).frame(width: 38, height: 38)
                            Image(systemName: entry.action.icon).foregroundColor(entry.action.color).font(.system(size: 16, weight: .bold))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(entry.action.rawValue.capitalized) \(entry.entity)")
                                .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                            Text(entry.detail).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                        }
                        Spacer()
                        Text(relativeTime(entry.date)).font(.system(size: 11, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    .padding(.vertical, 6)
                    Divider().background(AppColors.divider.opacity(0.5))
                }
            }
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter(); f.unitsStyle = .abbreviated
        return f.localizedString(for: date, relativeTo: Date())
    }
}
