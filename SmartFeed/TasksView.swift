//
//  TasksView.swift
//  SmartFeed
//

import SwiftUI

struct TasksView: View {
    @EnvironmentObject var store: DataStore
    @State private var showAdd = false
    @State private var filter = 0   // 0 all, 1 active, 2 done

    private var filtered: [CareTask] {
        switch filter {
        case 1: return store.tasks.filter { !$0.isDone }
        case 2: return store.tasks.filter { $0.isDone }
        default: return store.tasks
        }
    }

    var body: some View {
        ScreenScaffold(title: "Tasks", subtitle: "\(store.tasks.filter { !$0.isDone }.count) tasks to do") {
            HStack(spacing: 8) {
                SelectChip(title: "All", isSelected: filter == 0) { filter = 0 }
                SelectChip(title: "Active", isSelected: filter == 1) { filter = 1 }
                SelectChip(title: "Done", isSelected: filter == 2) { filter = 2 }
            }
            if filtered.isEmpty {
                EmptyStateView(icon: "checklist", title: "No tasks",
                               message: "Add tasks like “Clean coop” or “Check water”.")
            } else {
                ForEach(filtered) { task in
                    FarmCard(padding: 14) {
                        HStack(spacing: 12) {
                            Button { store.toggleTask(task); if !task.isDone { UINotificationFeedbackGenerator().notificationOccurred(.success) } } label: {
                                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 24)).foregroundColor(task.isDone ? AppColors.green : AppColors.textMuted)
                            }.buttonStyle(.plain)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(task.title)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppColors.textPrimary).strikethrough(task.isDone)
                                if !task.detail.isEmpty {
                                    Text(task.detail).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                                }
                                if let due = task.dueDate {
                                    Label(Fmt.dateTime(due), systemImage: "clock")
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundColor(due < Date() && !task.isDone ? AppColors.statusBad : AppColors.textMuted)
                                }
                            }
                            Spacer()
                            Button { store.deleteTask(task) } label: {
                                Image(systemName: "trash").foregroundColor(AppColors.textMuted)
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus") } } }
        .sheet(isPresented: $showAdd) { AddTaskView() }
    }
}

struct AddTaskView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    @State private var title = ""
    @State private var detail = ""
    @State private var hasDue = true
    @State private var due = Date().addingTimeInterval(3600)
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(label: "Title", placeholder: "e.g. Clean coop", text: $title, icon: "checklist")
                    LabeledTextEditor(label: "Detail", text: $detail)
                    Toggle(isOn: $hasDue) {
                        Text("Set due date").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    }.tint(AppColors.green)
                    if hasDue {
                        DatePicker("", selection: $due, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden().datePickerStyle(.compact)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppColors.cardAlt))
                    }
                    if let error = error { Text(error).font(.system(size: 13, weight: .semibold)).foregroundColor(AppColors.statusBad) }
                    PrimaryButton(title: "Add Task", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Add Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
        }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a title."; return }
        store.addTask(CareTask(title: title, detail: detail, dueDate: hasDue ? due : nil, isDone: false))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
