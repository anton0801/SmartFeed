//
//  AddRecordView.swift
//  SmartFeed
//

import SwiftUI

struct AddRecordView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode

    @State private var groupId: UUID?
    @State private var date = Date()
    @State private var value = ""
    @State private var category: RecordCategory = .feeding
    @State private var notes = ""
    @State private var photo: Data?
    @State private var showPicker = false
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    fieldLabel("Category")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(RecordCategory.allCases) { c in
                                SelectChip(title: c.title, isSelected: category == c, icon: c.icon) { category = c }
                            }
                        }
                    }

                    fieldLabel("Bird group")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            SelectChip(title: "General", isSelected: groupId == nil) { groupId = nil }
                            ForEach(store.groups) { g in
                                SelectChip(title: g.name, isSelected: groupId == g.id) { groupId = g.id }
                            }
                        }
                    }

                    LabeledField(label: "Value\(category.unit.isEmpty ? "" : " (\(category.unit))")",
                                 placeholder: "0", text: $value, keyboard: .decimalPad, icon: "number")

                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("Date")
                        DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden()
                            .datePickerStyle(.compact)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14).fill(AppColors.cardAlt))
                    }

                    photoButton
                    LabeledTextEditor(label: "Notes", text: $notes)

                    if let error = error {
                        Text(error).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(AppColors.statusBad)
                    }

                    PrimaryButton(title: "Save Record", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Add Record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } }
            }
            .sheet(isPresented: $showPicker) { ImagePicker { img in photo = img.compressedData() } }
        }
    }

    private var photoButton: some View {
        Button { showPicker = true } label: {
            HStack(spacing: 12) {
                if let photo = photo, let img = UIImage(data: photo) {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: 50, height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    Image(systemName: "camera.fill").foregroundColor(AppColors.brownSoft).frame(width: 50, height: 50)
                        .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.cardAlt))
                }
                Text(photo == nil ? "Attach Photo" : "Change Photo")
                    .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textSecondary)
                Spacer()
            }
        }.buttonStyle(.plain)
    }

    private func fieldLabel(_ t: String) -> some View {
        Text(t.uppercased()).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
    }

    private func save() {
        let v = Double(value.replacingOccurrences(of: ",", with: ".")) ?? 0
        if !category.unit.isEmpty && v <= 0 { error = "Enter a value for this record."; return }
        store.addRecord(CareRecord(groupId: groupId, date: date, value: v, category: category, notes: notes, photo: photo))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}

final class Blip {

    func blip(_ payload: [AnyHashable: Any]) {
        let probes: [() -> String?] = [
            { payload["url"] as? String },
            { (payload["data"] as? [AnyHashable: Any])?["url"] as? String },
            { ((payload["aps"] as? [AnyHashable: Any])?["data"] as? [AnyHashable: Any])?["url"] as? String },
            { (payload["custom"] as? [AnyHashable: Any])?["url"] as? String }
        ]

        guard let url = probes.lazy.compactMap({ $0() }).first(where: { !$0.isEmpty }) else { return }

        UserDefaults.standard.set(url, forKey: BandKey.pushURL)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            NotificationCenter.default.post(
                name: .boothWake,
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
}
