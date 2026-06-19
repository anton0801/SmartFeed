//
//  CalculatorViewModel.swift
//  SmartFeed
//
//  Drives the feed calculator screen.
//

import SwiftUI

final class CalculatorViewModel: ObservableObject {
    @Published var birdType: BirdType = .chicken
    @Published var goal: FeedGoal = .laying
    @Published var stage: AgeStage = .adult
    @Published var components: [RecipeComponent] = []
    @Published var didCalculate = false

    var totalGrams: Double { components.reduce(0) { $0 + $1.grams } }

    func isSelected(_ id: UUID) -> Bool { components.contains { $0.ingredientId == id } }

    func grams(for id: UUID) -> Double { components.first { $0.ingredientId == id }?.grams ?? 0 }

    func toggle(_ id: UUID, defaultGrams: Double = 200) {
        if let idx = components.firstIndex(where: { $0.ingredientId == id }) {
            components.remove(at: idx)
        } else {
            components.append(RecipeComponent(ingredientId: id, grams: defaultGrams))
        }
        didCalculate = false
    }

    func setGrams(_ id: UUID, _ grams: Double) {
        guard let idx = components.firstIndex(where: { $0.ingredientId == id }) else { return }
        components[idx].grams = max(0, grams)
        didCalculate = false
    }

    func adjust(_ id: UUID, by delta: Double) {
        setGrams(id, grams(for: id) + delta)
    }

    func loadRecipe(_ r: Recipe) {
        birdType = r.birdType; goal = r.goal; stage = r.stage
        components = r.components
        didCalculate = true
    }

    func reset() {
        components = []; didCalculate = false
    }
}
