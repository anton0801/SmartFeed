//
//  BirdGroupsView.swift
//  SmartFeed
//

import SwiftUI

struct BirdGroupsView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false
    @State private var editing: BirdGroup?
    @State private var typeFilter: BirdType?
    @State private var statusFilter: GroupStatus?

    private var filtered: [BirdGroup] {
        store.groups.filter { g in
            (typeFilter == nil || g.birdType == typeFilter) &&
            (statusFilter == nil || g.status == statusFilter)
        }
    }

    var body: some View {
        ScreenScaffold(title: "Bird Groups",
                       subtitle: "\(store.totalBirds) birds across \(store.groups.count) groups") {

            // Filters
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectChip(title: "All", isSelected: typeFilter == nil && statusFilter == nil) {
                        typeFilter = nil; statusFilter = nil
                    }
                    ForEach(BirdType.allCases) { t in
                        SelectChip(title: t.title, isSelected: typeFilter == t, icon: nil) {
                            typeFilter = (typeFilter == t) ? nil : t
                        }
                    }
                    ForEach(GroupStatus.allCases) { s in
                        SelectChip(title: s.title, isSelected: statusFilter == s) {
                            statusFilter = (statusFilter == s) ? nil : s
                        }
                    }
                }
            }

            if filtered.isEmpty {
                EmptyStateView(icon: "pawprint.fill", title: "No groups",
                               message: "Add your first bird group to begin tracking your flock.")
            } else {
                ForEach(filtered) { g in
                    GroupCard(group: g)
                        .onTapGesture { editing = g }
                        .contextMenu {
                            Button { editing = g } label: { Label("Edit", systemImage: "pencil") }
                            Button(role: .destructive) { store.deleteGroup(g) } label: { Label("Delete", systemImage: "trash") }
                        }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) { AddGroupView() }
        .sheet(item: $editing) { g in AddGroupView(existing: g) }
    }
}

private struct GroupCard: View {
    let group: BirdGroup
    var body: some View {
        FarmCard {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppColors.accent.opacity(0.18)).frame(width: 56, height: 56)
                    if let data = group.photo, let img = UIImage(data: data) {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        Text(group.birdType.emoji).font(.system(size: 28))
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(group.name).font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                        Spacer()
                        StatusPill(text: group.status.title, color: group.status.color)
                    }
                    Text("\(group.birdType.title) • \(group.count) birds • \(group.ageWeeks)w (\(group.stage.title))")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.textSecondary)
                    if !group.coop.isEmpty {
                        Label(group.coop, systemImage: "house.fill")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundColor(AppColors.textMuted)
                    }
                }
            }
        }
    }
}

// MARK: - Add / Edit group

struct AddGroupView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    var existing: BirdGroup?

    @State private var name = ""
    @State private var birdType: BirdType = .chicken
    @State private var count = ""
    @State private var ageWeeks = ""
    @State private var coop = ""
    @State private var notes = ""
    @State private var status: GroupStatus = .healthy
    @State private var photo: Data?
    @State private var showPicker = false
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    photoSection
                    LabeledField(label: "Group name", placeholder: "e.g. Layer Flock A", text: $name, icon: "tag.fill")

                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("Bird type")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(BirdType.allCases) { t in
                                    SelectChip(title: "\(t.emoji) \(t.title)", isSelected: birdType == t) { birdType = t }
                                }
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        LabeledField(label: "Count", placeholder: "0", text: $count, keyboard: .numberPad, icon: "number")
                        LabeledField(label: "Age (weeks)", placeholder: "0", text: $ageWeeks, keyboard: .numberPad, icon: "calendar")
                    }

                    coopPicker

                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("Status")
                        HStack(spacing: 8) {
                            ForEach(GroupStatus.allCases) { s in
                                SelectChip(title: s.title, isSelected: status == s) { status = s }
                            }
                        }
                    }

                    LabeledTextEditor(label: "Notes", text: $notes)

                    if let error = error {
                        Text(error).font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(AppColors.statusBad)
                    }

                    PrimaryButton(title: existing == nil ? "Save Group" : "Update Group", icon: "checkmark") { save() }
                        .padding(.top, 4)
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Add Group" : "Edit Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
            .sheet(isPresented: $showPicker) {
                ImagePicker { img in photo = img.compressedData() }
            }
            .onAppear(perform: loadExisting)
        }
    }

    private var photoSection: some View {
        HStack {
            Spacer()
            Button { showPicker = true } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(AppColors.cardAlt).frame(width: 110, height: 110)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppColors.divider, lineWidth: 1))
                    if let photo = photo, let img = UIImage(data: photo) {
                        Image(uiImage: img).resizable().scaledToFill().frame(width: 110, height: 110)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    } else {
                        VStack(spacing: 6) {
                            Image(systemName: "camera.fill").font(.system(size: 24)).foregroundColor(AppColors.brownSoft)
                            Text("Add Photo").font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(AppColors.textMuted)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            Spacer()
        }
    }

    private var coopPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldLabel("Coop / location")
            if store.coops.isEmpty {
                LabeledField(label: "", placeholder: "e.g. North Coop", text: $coop, icon: "house.fill")
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.coops) { c in
                            SelectChip(title: c.name, isSelected: coop == c.name) { coop = c.name }
                        }
                        SelectChip(title: "Other…", isSelected: false) { coop = "" }
                    }
                }
                if !store.coops.contains(where: { $0.name == coop }) {
                    LabeledField(label: "", placeholder: "Custom location", text: $coop)
                }
            }
        }
    }

    private func fieldLabel(_ t: String) -> some View {
        Text(t.uppercased()).font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(AppColors.textMuted)
    }

    private func loadExisting() {
        guard let g = existing else { return }
        name = g.name; birdType = g.birdType; count = "\(g.count)"; ageWeeks = "\(g.ageWeeks)"
        coop = g.coop; notes = g.notes; status = g.status; photo = g.photo
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a group name."; return }
        guard let c = Int(count), c > 0 else { error = "Enter a valid bird count."; return }
        let age = Int(ageWeeks) ?? 0
        var g = existing ?? BirdGroup(name: name, birdType: birdType, count: c, ageWeeks: age,
                                      coop: coop, notes: notes, status: status, photo: photo)
        g.name = name; g.birdType = birdType; g.count = c; g.ageWeeks = age
        g.coop = coop; g.notes = notes; g.status = status; g.photo = photo
        if existing == nil { store.addGroup(g) } else { store.updateGroup(g) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
