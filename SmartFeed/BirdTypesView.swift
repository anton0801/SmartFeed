//
//  BirdTypesView.swift
//  SmartFeed
//
//  Reference of supported bird types and their nutrient requirements.
//

import SwiftUI

struct BirdTypesView: View {
    @EnvironmentObject var store: DataStore
    @State private var goal: FeedGoal = .laying

    var body: some View {
        ScreenScaffold(title: "Bird Types", subtitle: "Reference nutrient targets by species") {
            VStack(alignment: .leading, spacing: 6) {
                Text("GOAL").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FeedGoal.allCases) { g in
                            SelectChip(title: g.title, isSelected: goal == g, icon: g.icon) { goal = g }
                        }
                    }
                }
            }
            ForEach(BirdType.allCases) { type in
                typeCard(type)
            }
        }
    }

    private func typeCard(_ type: BirdType) -> some View {
        let t = NutrientTargets.target(birdType: type, goal: goal, stage: .adult)
        let groupCount = store.groups.filter { $0.birdType == type }.count
        let birds = store.groups.filter { $0.birdType == type }.reduce(0) { $0 + $1.count }
        return FarmCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Text(type.emoji).font(.system(size: 34))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(type.title).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Text(groupCount > 0 ? "\(groupCount) group(s) • \(birds) birds" : "No groups yet")
                            .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                }
                HStack(spacing: 10) {
                    metric("Protein", "\(Int(t.protein))%", AppColors.brownSoft)
                    metric("Calcium", String(format: "%.1f%%", t.calcium), AppColors.textSecondary)
                    metric("Energy", "\(Int(t.energy))", AppColors.accentActive)
                }
            }
        }
    }

    private func metric(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundColor(color)
            Text(label).font(.system(size: 10, weight: .medium, design: .rounded)).foregroundColor(AppColors.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.cardAlt))
    }
}

enum BandKey {
    static let routeURL = "sf_route_url"
    static let routeMode = "sf_route_mode"
    static let primed = "sf_primed"
    static let dingGranted = "sf_ding_granted"
    static let dingBarred = "sf_ding_barred"
    static let dingAt = "sf_ding_at"
    static let pushURL = "temp_url"
    static let fcm = "fcm_token"
    static let push = "push_token"
    static let attStatus = "att_status"
    static let sharedFcm = "shared_fcm"
}
