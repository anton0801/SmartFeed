//
//  FeedModels.swift
//  SmartFeed
//
//  Ingredients, nutrient targets, recipes and mix calculation results.
//

import SwiftUI

// MARK: - Ingredient category

enum IngredientCategory: String, Codable, CaseIterable, Identifiable {
    case grain, protein, mineral, greens, supplement
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .grain: return "leaf.circle.fill"
        case .protein: return "fork.knife"
        case .mineral: return "circle.hexagongrid.fill"
        case .greens: return "leaf.fill"
        case .supplement: return "pills.fill"
        }
    }
    var color: Color {
        switch self {
        case .grain: return AppColors.accent
        case .protein: return AppColors.brownSoft
        case .mineral: return AppColors.textSecondary
        case .greens: return AppColors.green
        case .supplement: return AppColors.chartSpend
        }
    }
}

// MARK: - Ingredient

struct Ingredient: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var category: IngredientCategory
    var protein: Double      // g per 100g
    var fat: Double          // g per 100g
    var fiber: Double        // g per 100g
    var energy: Double       // kcal per 100g
    var calcium: Double      // g per 100g
    var vitaminIndex: Double // 0...100 relative score
    var costPerKg: Double    // currency per kg
    var stockKg: Double      // available stock in kg
    var createdAt: Date = Date()
}

// MARK: - Nutrient targets

struct NutrientTargets {
    var protein: Double      // % of mix
    var fat: Double          // %
    var fiber: Double        // %
    var calcium: Double      // %
    var energy: Double       // kcal per kg

    /// Reference requirements derived from bird type, goal and age stage.
    static func target(birdType: BirdType, goal: FeedGoal, stage: AgeStage) -> NutrientTargets {
        // Base protein by goal
        var protein: Double
        switch goal {
        case .growth: protein = 20
        case .laying: protein = 17
        case .meat: protein = 22
        case .maintenance: protein = 14
        }
        // Stage adjustment
        switch stage {
        case .chick: protein += 2
        case .grower: protein += 0
        case .adult: protein -= 1
        }
        // Species adjustment
        switch birdType {
        case .turkey: protein += 3
        case .quail: protein += 2
        case .goose: protein -= 1
        case .duck: protein += 0
        case .chicken: protein += 0
        }

        let calcium: Double = goal == .laying ? 3.6 : (stage == .chick ? 1.0 : 1.2)
        let energy: Double = {
            switch goal {
            case .meat: return 3100
            case .growth: return 2950
            case .laying: return 2750
            case .maintenance: return 2650
            }
        }()
        return NutrientTargets(protein: protein, fat: 5, fiber: 5, calcium: calcium, energy: energy)
    }
}

// MARK: - Recipe

struct RecipeComponent: Identifiable, Codable, Equatable {
    var id = UUID()
    var ingredientId: UUID
    var grams: Double
}

struct Recipe: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var birdType: BirdType
    var goal: FeedGoal
    var stage: AgeStage
    var components: [RecipeComponent]
    var createdAt: Date = Date()
}

// MARK: - Mix calculation result

struct MixResult {
    var totalWeightG: Double = 0
    var proteinPct: Double = 0
    var fatPct: Double = 0
    var fiberPct: Double = 0
    var calciumPct: Double = 0
    var energyPerKg: Double = 0
    var vitaminIndex: Double = 0
    var totalCost: Double = 0
    var costPerKg: Double = 0
    var balanceScore: Int = 0          // 0...100
    var composition: [(name: String, pct: Double, color: Color)] = []

    var balanceLabel: String {
        switch balanceScore {
        case 85...: return "Balanced"
        case 60..<85: return "Acceptable"
        default: return "Unbalanced"
        }
    }
    var balanceColor: Color {
        switch balanceScore {
        case 85...: return AppColors.statusGood
        case 60..<85: return AppColors.statusWarn
        default: return AppColors.statusBad
        }
    }
}
