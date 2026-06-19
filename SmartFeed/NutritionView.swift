//
//  NutritionView.swift
//  SmartFeed
//

import SwiftUI

struct NutritionView: View {
    @EnvironmentObject var store: DataStore

    private var proteinSources: [BarChartData] {
        store.ingredients.sorted { $0.protein > $1.protein }.prefix(6).map {
            BarChartData(label: shortName($0.name), value: $0.protein, color: AppColors.brownSoft)
        }
    }
    private var vitaminSources: [BarChartData] {
        store.ingredients.sorted { $0.vitaminIndex > $1.vitaminIndex }.prefix(6).map {
            BarChartData(label: shortName($0.name), value: $0.vitaminIndex, color: AppColors.green)
        }
    }
    private var categoryCounts: [(IngredientCategory, Int)] {
        IngredientCategory.allCases.map { c in (c, store.ingredients.filter { $0.category == c }.count) }
    }

    var body: some View {
        ScreenScaffold(title: "Nutrition", subtitle: "Understand your feed nutrients") {
            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Top Protein Sources").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Text("Grams of protein per 100 g").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    SimpleBarChart(data: proteinSources)
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Top Vitamin Sources").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Text("Relative vitamin index (0–100)").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    SimpleBarChart(data: vitaminSources)
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Library by Category").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    ForEach(categoryCounts, id: \.0) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.0.icon).foregroundColor(item.0.color).frame(width: 24)
                            Text(item.0.title).font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textSecondary)
                            Spacer()
                            Text("\(item.1)").font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        }
                    }
                }
            }

            FarmCard(background: AppColors.green.opacity(0.10)) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Balance tips", systemImage: "leaf.fill")
                        .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.greenActive)
                    tip("Layers need ~3.5% calcium — add shell grit.")
                    tip("Chicks and broilers need higher protein (20–24%).")
                    tip("Balance energy: too much grain lowers protein ratio.")
                    tip("Greens and premix raise the vitamin index cheaply.")
                }
            }
        }
    }

    private func tip(_ t: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(AppColors.green).font(.system(size: 13))
            Text(t).font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textSecondary)
        }
    }

    private func shortName(_ n: String) -> String {
        String(n.split(separator: " ").first ?? Substring(n))
    }
}
