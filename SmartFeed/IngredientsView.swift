//
//  IngredientsView.swift
//  SmartFeed
//

import SwiftUI

struct IngredientsView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false
    @State private var editing: Ingredient?
    @State private var categoryFilter: IngredientCategory?

    private var filtered: [Ingredient] {
        store.ingredients.filter { categoryFilter == nil || $0.category == categoryFilter }
    }

    var body: some View {
        ScreenScaffold(title: "Ingredients", subtitle: "\(store.ingredients.count) items in your library") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectChip(title: "All", isSelected: categoryFilter == nil) { categoryFilter = nil }
                    ForEach(IngredientCategory.allCases) { c in
                        SelectChip(title: c.title, isSelected: categoryFilter == c, icon: c.icon) {
                            categoryFilter = (categoryFilter == c) ? nil : c
                        }
                    }
                }
            }
            if filtered.isEmpty {
                EmptyStateView(icon: "leaf.circle.fill", title: "No ingredients",
                               message: "Add feed ingredients with their nutrient values to start calculating.")
            } else {
                ForEach(filtered) { ing in
                    IngredientCard(ing: ing)
                        .onTapGesture { editing = ing }
                        .contextMenu {
                            Button { editing = ing } label: { Label("Edit", systemImage: "pencil") }
                            Button(role: .destructive) { store.deleteIngredient(ing) } label: { Label("Delete", systemImage: "trash") }
                        }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus") } }
        }
        .sheet(isPresented: $showAdd) { AddIngredientView() }
        .sheet(item: $editing) { ing in AddIngredientView(existing: ing) }
    }
}

private struct IngredientCard: View {
    let ing: Ingredient
    var body: some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(ing.category.color.opacity(0.18)).frame(width: 44, height: 44)
                        Image(systemName: ing.category.icon).foregroundColor(ing.category.color).font(.system(size: 18, weight: .bold))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ing.name).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Text(ing.category.title).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Fmt.money(ing.costPerKg) + "/kg").font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(AppColors.brown)
                        Text("\(Fmt.short(ing.stockKg)) kg")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(ing.stockKg < 3 ? AppColors.statusBad : AppColors.textMuted)
                    }
                }
                HStack(spacing: 8) {
                    nutrientTag("P \(Int(ing.protein))")
                    nutrientTag("F \(Int(ing.fat))")
                    nutrientTag("\(Int(ing.energy)) kcal")
                    nutrientTag("Vit \(Int(ing.vitaminIndex))")
                }
            }
        }
    }
    private func nutrientTag(_ t: String) -> some View {
        Text(t).font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundColor(AppColors.textSecondary)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(AppColors.cardAlt))
    }
}

// MARK: - Add / Edit ingredient

struct AddIngredientView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    var existing: Ingredient?

    @State private var name = ""
    @State private var category: IngredientCategory = .grain
    @State private var protein = ""
    @State private var fat = ""
    @State private var fiber = ""
    @State private var energy = ""
    @State private var calcium = ""
    @State private var vitamin = ""
    @State private var cost = ""
    @State private var stock = ""
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(label: "Name", placeholder: "e.g. Corn", text: $name, icon: "tag.fill")
                    fieldLabel("Category")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(IngredientCategory.allCases) { c in
                                SelectChip(title: c.title, isSelected: category == c, icon: c.icon) { category = c }
                            }
                        }
                    }
                    Text("Per 100 g").font(.system(size: 12, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                    HStack(spacing: 12) {
                        LabeledField(label: "Protein (g)", placeholder: "0", text: $protein, keyboard: .decimalPad)
                        LabeledField(label: "Fat (g)", placeholder: "0", text: $fat, keyboard: .decimalPad)
                    }
                    HStack(spacing: 12) {
                        LabeledField(label: "Fiber (g)", placeholder: "0", text: $fiber, keyboard: .decimalPad)
                        LabeledField(label: "Energy (kcal)", placeholder: "0", text: $energy, keyboard: .decimalPad)
                    }
                    HStack(spacing: 12) {
                        LabeledField(label: "Calcium (g)", placeholder: "0", text: $calcium, keyboard: .decimalPad)
                        LabeledField(label: "Vitamins (0-100)", placeholder: "0", text: $vitamin, keyboard: .decimalPad)
                    }
                    HStack(spacing: 12) {
                        LabeledField(label: "Cost / kg", placeholder: "0", text: $cost, keyboard: .decimalPad, icon: "dollarsign")
                        LabeledField(label: "Stock (kg)", placeholder: "0", text: $stock, keyboard: .decimalPad, icon: "shippingbox")
                    }
                    if let error = error {
                        Text(error).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(AppColors.statusBad)
                    }
                    PrimaryButton(title: existing == nil ? "Save Ingredient" : "Update Ingredient", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Add Ingredient" : "Edit Ingredient")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } }
            }
            .onAppear(perform: loadExisting)
        }
    }

    private func fieldLabel(_ t: String) -> some View {
        Text(t.uppercased()).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
    }

    private func d(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }

    private func loadExisting() {
        guard let i = existing else { return }
        name = i.name; category = i.category
        protein = Fmt.short(i.protein); fat = Fmt.short(i.fat); fiber = Fmt.short(i.fiber)
        energy = Fmt.short(i.energy); calcium = Fmt.short(i.calcium); vitamin = Fmt.short(i.vitaminIndex)
        cost = String(format: "%.2f", i.costPerKg); stock = Fmt.short(i.stockKg)
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a name."; return }
        var ing = existing ?? Ingredient(name: name, category: category, protein: 0, fat: 0, fiber: 0,
                                         energy: 0, calcium: 0, vitaminIndex: 0, costPerKg: 0, stockKg: 0)
        ing.name = name; ing.category = category
        ing.protein = d(protein); ing.fat = d(fat); ing.fiber = d(fiber); ing.energy = d(energy)
        ing.calcium = d(calcium); ing.vitaminIndex = min(100, d(vitamin)); ing.costPerKg = d(cost); ing.stockKg = d(stock)
        if existing == nil { store.addIngredient(ing) } else { store.updateIngredient(ing) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}

enum Jam: Error {
    case blankReel(at: String)
    case crookedFreq(at: String)
    case dropped(stage: String)
    case throttled(cooldown: TimeInterval)
    case offAir(httpCode: Int)
    case pulled(reason: String)
    case garbled(at: String)

    var isSealed: Bool {
        switch self {
        case .offAir, .pulled:
            return true
        default:
            return false
        }
    }
}

