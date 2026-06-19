//
//  RecommendationsView.swift
//  SmartFeed
//

import SwiftUI

struct RecommendationsView: View {
    @EnvironmentObject var store: DataStore
    @State private var toast: String?

    var body: some View {
        ScreenScaffold(title: "Recommendations", subtitle: "Smart tips for your flock") {
            if store.recommendations.isEmpty {
                EmptyStateView(icon: "lightbulb.fill", title: "No tips yet",
                               message: "Add groups and recipes to get tailored recommendations.")
            } else {
                ForEach(store.recommendations) { rec in
                    FarmCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(AppColors.accent.opacity(0.2)).frame(width: 44, height: 44)
                                    Image(systemName: rec.icon).foregroundColor(AppColors.accentActive).font(.system(size: 18, weight: .bold))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rec.title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                                    Text(rec.detail).font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                                }
                                Spacer()
                                if rec.isSaved { Image(systemName: "bookmark.fill").foregroundColor(AppColors.brownSoft) }
                            }
                            HStack(spacing: 10) {
                                Button { store.addRecommendationToTasks(rec); toast = "Added to tasks" } label: {
                                    Label("Add to Tasks", systemImage: "plus")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundColor(AppColors.primaryButtonText)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.accent))
                                }.buttonStyle(.plain)
                                Button { store.saveRecommendation(rec); toast = rec.isSaved ? "Removed" : "Saved" } label: {
                                    Label(rec.isSaved ? "Saved" : "Save", systemImage: rec.isSaved ? "bookmark.fill" : "bookmark")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundColor(AppColors.secondaryButtonText)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.cardAlt))
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
        .toast($toast)
    }
}
