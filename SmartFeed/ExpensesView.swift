//
//  ExpensesView.swift
//  SmartFeed
//

import SwiftUI

struct ExpensesView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false
    @State private var filter: ExpenseCategory?

    private var filtered: [Expense] {
        store.expenses.filter { filter == nil || $0.category == filter }.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScreenScaffold(title: "Expenses", subtitle: "Track the cost of your flock") {
            FarmCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Total spent").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textMuted)
                            Text(Fmt.money(store.totalExpenses)).font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        }
                        Spacer()
                        ZStack {
                            Circle().fill(AppColors.chartSpend.opacity(0.18)).frame(width: 56, height: 56)
                            Image(systemName: "creditcard.fill").foregroundColor(AppColors.chartSpend).font(.system(size: 22, weight: .bold))
                        }
                    }
                    // Category breakdown bar
                    if store.totalExpenses > 0 {
                        GeometryReader { geo in
                            HStack(spacing: 2) {
                                ForEach(ExpenseCategory.allCases) { c in
                                    let amount = store.expenses(in: c)
                                    if amount > 0 {
                                        Rectangle().fill(c.color)
                                            .frame(width: max(2, geo.size.width * CGFloat(amount / store.totalExpenses)))
                                    }
                                }
                            }.clipShape(Capsule())
                        }.frame(height: 14)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                            ForEach(ExpenseCategory.allCases) { c in
                                let amount = store.expenses(in: c)
                                if amount > 0 {
                                    HStack(spacing: 6) {
                                        Circle().fill(c.color).frame(width: 8, height: 8)
                                        Text(c.title).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textSecondary)
                                        Spacer()
                                        Text(Fmt.money(amount)).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectChip(title: "All", isSelected: filter == nil) { filter = nil }
                    ForEach(ExpenseCategory.allCases) { c in
                        SelectChip(title: c.title, isSelected: filter == c, icon: c.icon) { filter = (filter == c) ? nil : c }
                    }
                }
            }

            if filtered.isEmpty {
                EmptyStateView(icon: "creditcard.fill", title: "No expenses",
                               message: "Add feed, medicine, transport and equipment costs.")
            } else {
                ForEach(filtered) { e in
                    FarmCard(padding: 14) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(e.category.color.opacity(0.18)).frame(width: 42, height: 42)
                                Image(systemName: e.category.icon).foregroundColor(e.category.color)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                                Text("\(e.category.title) • \(Fmt.date(e.date))").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                            }
                            Spacer()
                            Text(Fmt.money(e.amount)).font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundColor(AppColors.brown)
                        }
                    }
                    .contextMenu { Button(role: .destructive) { store.deleteExpense(e) } label: { Label("Delete", systemImage: "trash") } }
                }
            }
        }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus") } } }
        .sheet(isPresented: $showAdd) { AddExpenseView() }
    }
}

struct AddExpenseView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    @State private var title = ""
    @State private var amount = ""
    @State private var category: ExpenseCategory = .feed
    @State private var date = Date()
    @State private var notes = ""
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(label: "Title", placeholder: "e.g. Corn 50kg", text: $title, icon: "tag.fill")
                    LabeledField(label: "Amount", placeholder: "0.00", text: $amount, keyboard: .decimalPad, icon: "dollarsign")
                    Text("CATEGORY").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ExpenseCategory.allCases) { c in
                                SelectChip(title: c.title, isSelected: category == c, icon: c.icon) { category = c }
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("DATE").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                        DatePicker("", selection: $date, displayedComponents: [.date])
                            .labelsHidden().datePickerStyle(.compact)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppColors.cardAlt))
                    }
                    LabeledTextEditor(label: "Notes", text: $notes)
                    if let error = error { Text(error).font(.system(size: 13, weight: .semibold)).foregroundColor(AppColors.statusBad) }
                    PrimaryButton(title: "Add Expense", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
        }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a title."; return }
        let amt = Double(amount.replacingOccurrences(of: ",", with: ".")) ?? 0
        guard amt > 0 else { error = "Enter a valid amount."; return }
        store.addExpense(Expense(title: title, amount: amt, category: category, date: date, notes: notes))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
