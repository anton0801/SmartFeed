//
//  RecipesView.swift
//  SmartFeed
//

import SwiftUI
import Foundation

protocol Wire {
    func poll(deviceID: String) async throws -> [String: Any]
}

struct RecipesView: View {
    @EnvironmentObject var store: DataStore
    @State private var typeFilter: BirdType?

    private var filtered: [Recipe] {
        store.recipes.filter { typeFilter == nil || $0.birdType == typeFilter }
    }

    var body: some View {
        ScreenScaffold(title: "Recipes", subtitle: "\(store.recipes.count) saved feed mixes") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectChip(title: "All", isSelected: typeFilter == nil) { typeFilter = nil }
                    ForEach(BirdType.allCases) { t in
                        SelectChip(title: "\(t.emoji) \(t.title)", isSelected: typeFilter == t) {
                            typeFilter = (typeFilter == t) ? nil : t
                        }
                    }
                }
            }
            if filtered.isEmpty {
                EmptyStateView(icon: "list.bullet.rectangle.fill", title: "No recipes yet",
                               message: "Use the calculator to build and save a balanced feed mix.")
            } else {
                ForEach(filtered) { r in
                    NavigationLink(destination: RecipeDetailView(recipe: r)) {
                        RecipeCard(recipe: r)
                    }.buttonStyle(.plain)
                }
            }
        }
    }
}

private struct RecipeCard: View {
    @EnvironmentObject var store: DataStore
    let recipe: Recipe
    var body: some View {
        let result = store.mixResult(components: recipe.components, birdType: recipe.birdType,
                                     goal: recipe.goal, stage: recipe.stage)
        return FarmCard {
            HStack(spacing: 14) {
                ZStack {
                    RingProgress(progress: Double(result.balanceScore)/100, lineWidth: 8, tint: result.balanceColor)
                        .frame(width: 56, height: 56)
                    Text("\(result.balanceScore)").font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundColor(AppColors.textPrimary)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(recipe.name).font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.textPrimary).lineLimit(1)
                    Text("\(recipe.birdType.emoji) \(recipe.birdType.title) • \(recipe.goal.title)")
                        .font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textSecondary)
                    Text("\(recipe.components.count) ingredients • \(Fmt.money(result.totalCost))")
                        .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(AppColors.textMuted)
            }
        }
    }
}

struct RecipeDetailView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    let recipe: Recipe
    @State private var toast: String?
    @State private var showDelete = false

    private var result: MixResult {
        store.mixResult(components: recipe.components, birdType: recipe.birdType, goal: recipe.goal, stage: recipe.stage)
    }
    private var target: NutrientTargets {
        NutrientTargets.target(birdType: recipe.birdType, goal: recipe.goal, stage: recipe.stage)
    }

    var body: some View {
        ScreenScaffold(title: recipe.name) {
            FarmCard {
                HStack(spacing: 18) {
                    ZStack {
                        RingProgress(progress: Double(result.balanceScore)/100, lineWidth: 12, tint: result.balanceColor)
                            .frame(width: 92, height: 92)
                        VStack(spacing: 0) {
                            Text("\(result.balanceScore)").font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundColor(AppColors.textPrimary)
                            Text("score").font(.system(size: 10, design: .rounded)).foregroundColor(AppColors.textMuted)
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        StatusPill(text: result.balanceLabel, color: result.balanceColor)
                        Text("\(recipe.birdType.emoji) \(recipe.birdType.title)")
                            .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textSecondary)
                        Text("\(recipe.goal.title) • \(recipe.stage.title)")
                            .font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                        Text("Total \(Int(result.totalWeightG)) g • \(Fmt.money(result.totalCost))")
                            .font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(AppColors.brown)
                    }
                    Spacer()
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Nutrients").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    NutrientBar(label: "Protein", value: result.proteinPct, target: target.protein, unit: "%", tint: AppColors.brownSoft)
                    NutrientBar(label: "Fat", value: result.fatPct, target: max(target.fat,1), unit: "%", tint: AppColors.accentActive)
                    NutrientBar(label: "Calcium", value: result.calciumPct, target: target.calcium, unit: "%", tint: AppColors.textSecondary)
                    NutrientBar(label: "Vitamins", value: result.vitaminIndex, target: 60, unit: "", tint: AppColors.green)
                    HStack {
                        Text("Energy").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textSecondary)
                        Spacer()
                        Text("\(Int(result.energyPerKg)) kcal/kg").font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                    }
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ingredients").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    ForEach(recipe.components) { comp in
                        if let ing = store.ingredient(comp.ingredientId) {
                            HStack(spacing: 10) {
                                Image(systemName: ing.category.icon).foregroundColor(ing.category.color)
                                Text(ing.name).font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textSecondary)
                                Spacer()
                                Text("\(Int(comp.grams)) g").font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }
                    }
                }
            }

            PrimaryButton(title: "Mix Batch (deduct stock)", icon: "tray.and.arrow.down.fill") {
                store.mixBatch(recipe)
                toast = "Batch mixed — stock updated"
            }
            SecondaryButton(title: "Delete Recipe", icon: "trash") { showDelete = true }
        }
        .toast($toast)
        .alert(isPresented: $showDelete) {
            Alert(title: Text("Delete recipe?"),
                  message: Text("This cannot be undone."),
                  primaryButton: .destructive(Text("Delete")) {
                      store.deleteRecipe(recipe); presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
    }
}

final class NewsWire: Wire {

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 28
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    func poll(deviceID: String) async throws -> [String: Any] {
        guard let url = feed(deviceID) else {
            throw Jam.crookedFreq(at: "wire.url")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (bytes, response) = try await session.bytes(for: request)

        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw Jam.dropped(stage: "wire.http")
        }

        let blob = try await bytes.reduce(into: Data()) { chunk, byte in
            chunk.append(byte)
        }

        guard let json = try JSONSerialization.jsonObject(with: blob) as? [String: Any] else {
            throw Jam.garbled(at: "wire.json")
        }

        return json
    }

    private func feed(_ deviceID: String) -> URL? {
        var comps = URLComponents(string: "https://gcdsdk.appsflyer.com/install_data/v4.0/id\(Band.appCode)")
        comps?.queryItems = [
            URLQueryItem(name: "devkey", value: Band.wireKey),
            URLQueryItem(name: "device_id", value: deviceID)
        ]
        return comps?.url
    }
}
