//
//  StockView.swift
//  SmartFeed
//

import SwiftUI

struct StockView: View {
    @EnvironmentObject var store: DataStore
    @AppStorage("settings.useImperial") private var useImperial = false   // live unit updates
    @State private var restocking: Ingredient?
    @State private var toast: String?

    private var sorted: [Ingredient] { store.ingredients.sorted { $0.stockKg < $1.stockKg } }
    private var totalValue: Double { store.ingredients.reduce(0) { $0 + $1.stockKg * $1.costPerKg } }
    private var totalKg: Double { store.ingredients.reduce(0) { $0 + $1.stockKg } }

    var body: some View {
        ScreenScaffold(title: "Stock", subtitle: "Manage ingredient inventory") {
            HStack(spacing: 12) {
                StatTile(title: "Total stock", value: Measure.weight(totalKg), icon: "shippingbox.fill", tint: AppColors.brownSoft)
                StatTile(title: "Stock value", value: Fmt.money(totalValue), icon: "dollarsign.circle.fill", tint: AppColors.green)
            }

            let low = store.ingredients.filter { $0.stockKg < 3 }
            if !low.isEmpty {
                FarmCard(background: AppColors.statusWarn.opacity(0.12)) {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(AppColors.statusWarn)
                        Text("\(low.count) ingredient\(low.count == 1 ? "" : "s") running low")
                            .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Spacer()
                    }
                }
            }

            SectionHeader(title: "Inventory")
            ForEach(sorted) { ing in
                FarmCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: ing.category.icon).foregroundColor(ing.category.color)
                            Text(ing.name).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                            Spacer()
                            Text(Measure.weight(ing.stockKg))
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundColor(ing.stockKg < 1 ? AppColors.statusBad : (ing.stockKg < 3 ? AppColors.statusWarn : AppColors.green))
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(AppColors.cardAlt).frame(height: 10)
                                Capsule()
                                    .fill(ing.stockKg < 3 ? AppColors.statusWarn : AppColors.green)
                                    .frame(width: max(6, geo.size.width * CGFloat(min(ing.stockKg / 30, 1))), height: 10)
                            }
                        }.frame(height: 10)
                        HStack {
                            Text("Worth \(Fmt.money(ing.stockKg * ing.costPerKg))")
                                .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                            Spacer()
                            Button {
                                restocking = ing
                            } label: {
                                Label("Restock", systemImage: "plus.circle.fill")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(AppColors.green)
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .sheet(item: $restocking) { ing in
            RestockSheet(ingredient: ing) { added in
                store.restock(ing, addKg: added)
                toast = "Added \(Fmt.short(added)) kg to \(ing.name)"
            }
        }
        .toast($toast)
    }
}

struct RestockSheet: View {
    @Environment(\.presentationMode) var presentationMode
    let ingredient: Ingredient
    var onAdd: (Double) -> Void
    @State private var amount = "10"

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 18) {
                FarmCard {
                    HStack {
                        Image(systemName: ingredient.category.icon).foregroundColor(ingredient.category.color)
                        Text(ingredient.name).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Spacer()
                        Text("\(Fmt.short(ingredient.stockKg)) kg").font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(AppColors.textMuted)
                    }
                }
                LabeledField(label: "Add amount (kg)", placeholder: "0", text: $amount, keyboard: .decimalPad, icon: "plus")
                HStack(spacing: 8) {
                    ForEach([5.0, 10.0, 25.0, 50.0], id: \.self) { v in
                        SelectChip(title: "+\(Int(v))", isSelected: amount == Fmt.short(v)) { amount = Fmt.short(v) }
                    }
                }
                PrimaryButton(title: "Add to Stock", icon: "checkmark") {
                    let v = Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0
                    if v > 0 { onAdd(v) }
                    presentationMode.wrappedValue.dismiss()
                }
                Spacer()
            }
            .padding(18)
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Restock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
        }
    }
}
