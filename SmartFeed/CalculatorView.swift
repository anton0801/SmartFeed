//
//  CalculatorView.swift
//  SmartFeed
//
//  The core feed-mix calculator. Pick bird type, goal and stage, add
//  ingredients with weights, and see the resulting nutrient balance, cost
//  and composition. Results are computed live from the DataStore.
//

import SwiftUI

struct CalculatorView: View {
    @EnvironmentObject var store: DataStore
    @StateObject private var vm = CalculatorViewModel()
    @State private var showSave = false
    @State private var toast: String?

    private var result: MixResult {
        store.mixResult(components: vm.components, birdType: vm.birdType, goal: vm.goal, stage: vm.stage)
    }
    private var target: NutrientTargets {
        NutrientTargets.target(birdType: vm.birdType, goal: vm.goal, stage: vm.stage)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                parameters
                if !vm.components.isEmpty { mixSection }
                addSection
                if !vm.components.isEmpty {
                    resultsSection
                    actionButtons
                }
                TabBarSpacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
        }
        .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
        .navigationTitle("Feed Calculator")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { vm.reset() } label: { Image(systemName: "arrow.counterclockwise") }
                    .disabled(vm.components.isEmpty)
            }
        }
        .sheet(isPresented: $showSave) {
            SaveRecipeSheet(vm: vm, result: result)
        }
        .toast($toast)
    }

    // MARK: Parameters
    private var parameters: some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 14) {
                chipRow(title: "Bird type") {
                    ForEach(BirdType.allCases) { t in
                        SelectChip(title: "\(t.emoji) \(t.title)", isSelected: vm.birdType == t) { vm.birdType = t; vm.didCalculate = false }
                    }
                }
                chipRow(title: "Goal") {
                    ForEach(FeedGoal.allCases) { g in
                        SelectChip(title: g.title, isSelected: vm.goal == g, icon: g.icon) { vm.goal = g; vm.didCalculate = false }
                    }
                }
                chipRow(title: "Age stage") {
                    ForEach(AgeStage.allCases) { s in
                        SelectChip(title: s.title, isSelected: vm.stage == s) { vm.stage = s; vm.didCalculate = false }
                    }
                }
                HStack(spacing: 16) {
                    targetBadge("Protein", "\(Int(target.protein))%")
                    targetBadge("Calcium", String(format: "%.1f%%", target.calcium))
                    targetBadge("Energy", "\(Int(target.energy))")
                }
                .padding(.top, 2)
            }
        }
    }

    private func targetBadge(_ t: String, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundColor(AppColors.brown)
            Text("target \(t)").font(.system(size: 10, weight: .medium, design: .rounded)).foregroundColor(AppColors.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.cardAlt))
    }

    private func chipRow<C: View>(title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
            ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 8) { content() } }
        }
    }

    // MARK: Current mix
    private var mixSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "Your Mix")
                Spacer()
                Text("\(Int(vm.totalGrams)) g")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.brownSoft)
            }
            ForEach(vm.components) { comp in
                if let ing = store.ingredient(comp.ingredientId) {
                    mixRow(ing, comp)
                }
            }
        }
    }

    private func mixRow(_ ing: Ingredient, _ comp: RecipeComponent) -> some View {
        FarmCard(padding: 14) {
            VStack(spacing: 10) {
                HStack {
                    Image(systemName: ing.category.icon).foregroundColor(ing.category.color)
                    Text(ing.name).font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColors.textPrimary)
                    Spacer()
                    Button { vm.toggle(ing.id) } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(AppColors.textMuted)
                    }.buttonStyle(.plain)
                }
                HStack(spacing: 12) {
                    stepButton("minus") { vm.adjust(ing.id, by: -50) }
                    VStack(spacing: 2) {
                        Text("\(Int(comp.grams)) g").font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                        Text(vm.totalGrams > 0 ? "\(Int(comp.grams / vm.totalGrams * 100))% of mix" : "")
                            .font(.system(size: 11, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    stepButton("plus") { vm.adjust(ing.id, by: 50) }
                }
                Slider(value: Binding(
                    get: { comp.grams },
                    set: { vm.setGrams(ing.id, $0) }), in: 0...1000, step: 10)
                    .tint(AppColors.accentActive)
            }
        }
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: { UIImpactFeedbackGenerator(style: .light).impactOccurred(); action() }) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold))
                .foregroundColor(AppColors.brown)
                .frame(width: 40, height: 40)
                .background(Circle().fill(AppColors.cardAlt))
        }.buttonStyle(.plain)
    }

    // MARK: Add ingredients
    private var addSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Add Ingredients")
            let available = store.ingredients.filter { !vm.isSelected($0.id) }
            if available.isEmpty {
                FarmCard { Text("All ingredients added to the mix.")
                    .font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted) }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(available) { ing in
                        Button { vm.toggle(ing.id) } label: { addCard(ing) }.buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func addCard(_ ing: Ingredient) -> some View {
        FarmCard(padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: ing.category.icon).foregroundColor(ing.category.color)
                    Spacer()
                    Image(systemName: "plus.circle.fill").foregroundColor(AppColors.green)
                }
                Text(ing.name).font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.textPrimary).lineLimit(1)
                Text("Prot \(Int(ing.protein))g • \(Fmt.money(ing.costPerKg))/kg")
                    .font(.system(size: 11, design: .rounded)).foregroundColor(AppColors.textMuted)
            }
        }
    }

    // MARK: Results
    private var resultsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Result")
            FarmCard {
                VStack(spacing: 16) {
                    HStack(spacing: 18) {
                        ZStack {
                            RingProgress(progress: Double(result.balanceScore) / 100, lineWidth: 12, tint: result.balanceColor)
                                .frame(width: 96, height: 96)
                            VStack(spacing: 0) {
                                Text("\(result.balanceScore)").font(.system(size: 26, weight: .heavy, design: .rounded))
                                    .foregroundColor(AppColors.textPrimary)
                                Text("score").font(.system(size: 10, design: .rounded)).foregroundColor(AppColors.textMuted)
                            }
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            StatusPill(text: result.balanceLabel, color: result.balanceColor)
                            costRow("Total cost", Fmt.money(result.totalCost))
                            costRow("Cost / kg", Fmt.money(result.costPerKg))
                            costRow("Energy", "\(Int(result.energyPerKg)) kcal/kg")
                        }
                        Spacer()
                    }

                    Divider().background(AppColors.divider)

                    NutrientBar(label: "Protein", value: result.proteinPct, target: target.protein, unit: "%", tint: AppColors.brownSoft)
                    NutrientBar(label: "Fat", value: result.fatPct, target: max(target.fat, 1), unit: "%", tint: AppColors.accentActive)
                    NutrientBar(label: "Fiber", value: result.fiberPct, target: max(target.fiber, 1), unit: "%", tint: AppColors.green)
                    NutrientBar(label: "Calcium", value: result.calciumPct, target: target.calcium, unit: "%", tint: AppColors.textSecondary)
                    NutrientBar(label: "Vitamins", value: result.vitaminIndex, target: 60, unit: "", tint: AppColors.greenSoft)
                }
            }
            compositionCard
        }
        .transition(.opacity)
    }

    private func costRow(_ label: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(label).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            Text(value).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
        }
    }

    private var compositionCard: some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Recipe Composition")
                    .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(Array(result.composition.enumerated()), id: \.offset) { _, c in
                            Rectangle().fill(c.color)
                                .frame(width: max(2, geo.size.width * CGFloat(c.pct / 100)))
                        }
                    }
                    .clipShape(Capsule())
                }
                .frame(height: 16)
                ForEach(Array(result.composition.enumerated()), id: \.offset) { _, c in
                    HStack(spacing: 8) {
                        Circle().fill(c.color).frame(width: 10, height: 10)
                        Text(c.name).font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textSecondary)
                        Spacer()
                        Text("\(Int(c.pct))%").font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                    }
                }
            }
        }
    }

    // MARK: Actions
    private var actionButtons: some View {
        VStack(spacing: 12) {
            PrimaryButton(title: "Calculate Mix", icon: "function") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { vm.didCalculate = true }
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                toast = "Mix balanced: \(result.balanceLabel) (\(result.balanceScore))"
            }
            SecondaryButton(title: "Save Recipe", icon: "square.and.arrow.down") {
                showSave = true
            }
        }
    }
}

// MARK: - Save recipe sheet

struct SaveRecipeSheet: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var vm: CalculatorViewModel
    let result: MixResult
    @State private var name = ""

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 18) {
                FarmCard {
                    HStack(spacing: 14) {
                        ZStack {
                            RingProgress(progress: Double(result.balanceScore)/100, lineWidth: 9, tint: result.balanceColor)
                                .frame(width: 64, height: 64)
                            Text("\(result.balanceScore)").font(.system(size: 18, weight: .heavy, design: .rounded))
                                .foregroundColor(AppColors.textPrimary)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(vm.birdType.title) • \(vm.goal.title)")
                                .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                            Text("\(Int(vm.totalGrams)) g • \(Fmt.money(result.totalCost))")
                                .font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                        }
                        Spacer()
                    }
                }
                LabeledField(label: "Recipe name", placeholder: "e.g. Layer Mix Spring", text: $name, icon: "tag.fill")
                PrimaryButton(title: "Save Recipe", icon: "checkmark") {
                    let recipeName = name.trimmingCharacters(in: .whitespaces).isEmpty
                        ? "\(vm.birdType.title) \(vm.goal.title) Mix" : name
                    store.addRecipe(Recipe(name: recipeName, birdType: vm.birdType, goal: vm.goal,
                                           stage: vm.stage, components: vm.components))
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    presentationMode.wrappedValue.dismiss()
                }
                Spacer()
            }
            .padding(18)
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Save Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
    }
}
