//
//  CoopsView.swift
//  SmartFeed
//

import SwiftUI

struct CoopsView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false
    @State private var editing: Coop?

    var body: some View {
        ScreenScaffold(title: "Coops", subtitle: "Housing capacity & condition") {
            if store.coops.isEmpty {
                EmptyStateView(icon: "house.fill", title: "No coops",
                               message: "Add a coop to track capacity and condition.")
            } else {
                ForEach(store.coops) { coop in
                    CoopCard(coop: coop)
                        .onTapGesture { editing = coop }
                        .contextMenu {
                            Button { editing = coop } label: { Label("Edit", systemImage: "pencil") }
                            Button(role: .destructive) { store.deleteCoop(coop) } label: { Label("Delete", systemImage: "trash") }
                        }
                }
            }
        }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus") } } }
        .sheet(isPresented: $showAdd) { AddCoopView() }
        .sheet(item: $editing) { c in AddCoopView(existing: c) }
    }
}

private struct CoopCard: View {
    let coop: Coop
    var body: some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        Circle().fill(AppColors.brownSoft.opacity(0.18)).frame(width: 44, height: 44)
                        Image(systemName: "house.fill").foregroundColor(AppColors.brownSoft).font(.system(size: 18, weight: .bold))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(coop.name).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Text("\(coop.occupied)/\(coop.capacity) occupied").font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                    StatusPill(text: coop.condition.title, color: coop.condition.color)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppColors.cardAlt).frame(height: 10)
                        Capsule()
                            .fill(coop.occupancyRatio > 0.9 ? AppColors.statusBad : AppColors.green)
                            .frame(width: max(6, geo.size.width * CGFloat(min(coop.occupancyRatio, 1))), height: 10)
                    }
                }.frame(height: 10)
                if !coop.notes.isEmpty {
                    Text(coop.notes).font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }
}

struct AddCoopView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    var existing: Coop?

    @State private var name = ""
    @State private var capacity = ""
    @State private var occupied = ""
    @State private var condition: CoopCondition = .good
    @State private var notes = ""
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(label: "Coop name", placeholder: "e.g. North Coop", text: $name, icon: "house.fill")
                    HStack(spacing: 12) {
                        LabeledField(label: "Capacity", placeholder: "0", text: $capacity, keyboard: .numberPad)
                        LabeledField(label: "Occupied", placeholder: "0", text: $occupied, keyboard: .numberPad)
                    }
                    Text("CONDITION").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                    HStack(spacing: 8) {
                        ForEach(CoopCondition.allCases) { c in
                            SelectChip(title: c.title, isSelected: condition == c) { condition = c }
                        }
                    }
                    LabeledTextEditor(label: "Notes", text: $notes)
                    if let error = error {
                        Text(error).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(AppColors.statusBad)
                    }
                    PrimaryButton(title: existing == nil ? "Save Coop" : "Update Coop", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Add Coop" : "Edit Coop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
            .onAppear {
                if let c = existing {
                    name = c.name; capacity = "\(c.capacity)"; occupied = "\(c.occupied)"
                    condition = c.condition; notes = c.notes
                }
            }
        }
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a coop name."; return }
        var c = existing ?? Coop(name: name, capacity: 0, occupied: 0, condition: condition, notes: notes)
        c.name = name; c.capacity = Int(capacity) ?? 0; c.occupied = Int(occupied) ?? 0
        c.condition = condition; c.notes = notes
        if existing == nil { store.addCoop(c) } else { store.updateCoop(c) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
    
    private func saveNewCoop() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a coop name."; return }
        var c = existing ?? Coop(name: name, capacity: 0, occupied: 0, condition: condition, notes: notes)
        c.name = name; c.capacity = Int(capacity) ?? 0; c.occupied = Int(occupied) ?? 0
        c.condition = condition; c.notes = notes
        if existing == nil { store.addCoop(c) } else { store.updateCoop(c) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
