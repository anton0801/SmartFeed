//
//  NotesView.swift
//  SmartFeed
//

import SwiftUI

struct NotesView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false

    var body: some View {
        ScreenScaffold(title: "Notes & Photos", subtitle: "\(store.notes.count) saved notes") {
            if store.notes.isEmpty {
                EmptyStateView(icon: "note.text", title: "No notes yet",
                               message: "Capture observations and attach photos to your groups.")
            } else {
                ForEach(store.notes) { note in
                    NoteCard(note: note)
                        .contextMenu {
                            Button(role: .destructive) { store.deleteNote(note) } label: { Label("Delete", systemImage: "trash") }
                        }
                }
            }
        }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus") } } }
        .sheet(isPresented: $showAdd) { AddNoteView() }
    }
}

private struct NoteCard: View {
    @EnvironmentObject var store: DataStore
    let note: Note
    var body: some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 10) {
                if let data = note.photo, let img = UIImage(data: data) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: 160).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                HStack {
                    Text(note.title).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Spacer()
                    Text(Fmt.date(note.createdAt)).font(.system(size: 11, design: .rounded)).foregroundColor(AppColors.textMuted)
                }
                if !note.body.isEmpty {
                    Text(note.body).font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textSecondary)
                }
                if let gid = note.groupId, let g = store.groups.first(where: { $0.id == gid }) {
                    Label(g.name, systemImage: "pawprint.fill")
                        .font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundColor(AppColors.brownSoft)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(AppColors.cardAlt))
                }
            }
        }
    }
}

struct AddNoteView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    @State private var title = ""
    @State private var body_ = ""
    @State private var groupId: UUID?
    @State private var photo: Data?
    @State private var showPicker = false
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Button { showPicker = true } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AppColors.cardAlt)
                                .frame(height: photo == nil ? 120 : 200)
                                .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppColors.divider, lineWidth: 1))
                            if let photo = photo, let img = UIImage(data: photo) {
                                Image(uiImage: img).resizable().scaledToFill().frame(height: 200).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            } else {
                                VStack(spacing: 8) {
                                    Image(systemName: "photo.badge.plus").font(.system(size: 28)).foregroundColor(AppColors.brownSoft)
                                    Text("Add Photo").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textMuted)
                                }
                            }
                        }
                    }.buttonStyle(.plain)

                    LabeledField(label: "Title", placeholder: "e.g. Molting observed", text: $title, icon: "note.text")
                    LabeledTextEditor(label: "Note", text: $body_)

                    Text("ATTACH TO GROUP").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            SelectChip(title: "None", isSelected: groupId == nil) { groupId = nil }
                            ForEach(store.groups) { g in
                                SelectChip(title: g.name, isSelected: groupId == g.id) { groupId = g.id }
                            }
                        }
                    }
                    if let error = error { Text(error).font(.system(size: 13, weight: .semibold)).foregroundColor(AppColors.statusBad) }
                    PrimaryButton(title: "Save Note", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Add Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
            .sheet(isPresented: $showPicker) { ImagePicker { img in photo = img.compressedData() } }
        }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a title."; return }
        store.addNote(Note(title: title, body: body_, photo: photo, groupId: groupId))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
