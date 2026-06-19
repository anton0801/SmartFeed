//
//  CalendarView.swift
//  SmartFeed
//

import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var store: DataStore
    @State private var month = Date()
    @State private var selected = Date()
    @State private var showAdd = false

    private let cal = Calendar.current
    private let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    private var monthDays: [Date?] {
        guard let interval = cal.dateInterval(of: .month, for: month) else { return [] }
        let firstDay = interval.start
        let weekdayOffset = (cal.component(.weekday, from: firstDay) - cal.firstWeekday + 7) % 7
        let daysInMonth = cal.range(of: .day, in: .month, for: month)?.count ?? 30
        var result: [Date?] = Array(repeating: nil, count: weekdayOffset)
        for d in 0..<daysInMonth {
            result.append(cal.date(byAdding: .day, value: d, to: firstDay))
        }
        return result
    }

    private func events(on date: Date) -> [CalendarEvent] {
        store.events.filter { cal.isDate($0.date, inSameDayAs: date) }.sorted { $0.date < $1.date }
    }

    var body: some View {
        ScreenScaffold(title: "Calendar", subtitle: "Plan care, feeding & treatments") {
            FarmCard {
                VStack(spacing: 12) {
                    HStack {
                        Button { changeMonth(-1) } label: { Image(systemName: "chevron.left").foregroundColor(AppColors.brown) }
                        Spacer()
                        Text(monthTitle).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Spacer()
                        Button { changeMonth(1) } label: { Image(systemName: "chevron.right").foregroundColor(AppColors.brown) }
                    }
                    HStack {
                        ForEach(weekdaySymbols, id: \.self) { s in
                            Text(s).font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(AppColors.textMuted).frame(maxWidth: .infinity)
                        }
                    }
                    LazyVGrid(columns: cols, spacing: 6) {
                        ForEach(Array(monthDays.enumerated()), id: \.offset) { _, day in
                            if let day = day { dayCell(day) } else { Color.clear.frame(height: 40) }
                        }
                    }
                }
            }

            HStack {
                SectionHeader(title: "Events on \(Fmt.date(selected, style: .medium))")
                Spacer()
                Button("Today") { withAnimation { month = Date(); selected = Date() } }
                    .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(AppColors.brownSoft)
            }

            let dayEvents = events(on: selected)
            if dayEvents.isEmpty {
                FarmCard { Text("No events. Tap “+” to add one.")
                    .font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textMuted) }
            } else {
                ForEach(dayEvents) { e in
                    FarmCard(padding: 14) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(e.category.color.opacity(0.2)).frame(width: 42, height: 42)
                                Image(systemName: e.category.icon).foregroundColor(e.category.color)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                                Text("\(e.category.title) • \(timeString(e.date))")
                                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                            }
                            Spacer()
                            Button { store.deleteEvent(e) } label: {
                                Image(systemName: "trash").foregroundColor(AppColors.textMuted)
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus") } } }
        .sheet(isPresented: $showAdd) { AddEventView(defaultDate: selected) }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = cal.isDate(day, inSameDayAs: selected)
        let isToday = cal.isDateInToday(day)
        let dayEvents = events(on: day)
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selected = day }
        } label: {
            VStack(spacing: 3) {
                Text("\(cal.component(.day, from: day))")
                    .font(.system(size: 14, weight: isSelected ? .heavy : .medium, design: .rounded))
                    .foregroundColor(isSelected ? AppColors.primaryButtonText : (isToday ? AppColors.brown : AppColors.textSecondary))
                HStack(spacing: 2) {
                    ForEach(Array(dayEvents.prefix(3).enumerated()), id: \.offset) { _, e in
                        Circle().fill(e.category.color).frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? AppColors.accent : (isToday ? AppColors.cardAlt : Color.clear))
            )
        }.buttonStyle(.plain)
    }

    private var monthTitle: String {
        let f = DateFormatter(); f.dateFormat = "LLLL yyyy"; return f.string(from: month)
    }
    private var weekdaySymbols: [String] {
        let f = DateFormatter(); let s = f.veryShortWeekdaySymbols ?? ["S","M","T","W","T","F","S"]
        let start = cal.firstWeekday - 1
        return Array(s[start...] + s[..<start])
    }
    private func timeString(_ d: Date) -> String {
        let f = DateFormatter(); f.timeStyle = .short; f.dateStyle = .none; return f.string(from: d)
    }
    private func changeMonth(_ delta: Int) {
        if let m = cal.date(byAdding: .month, value: delta, to: month) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { month = m }
        }
    }
}

struct AddEventView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.presentationMode) var presentationMode
    var defaultDate: Date
    @State private var title = ""
    @State private var date = Date()
    @State private var category: EventCategory = .care
    @State private var notes = ""
    @State private var error: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(label: "Title", placeholder: "e.g. Vaccination", text: $title, icon: "calendar")
                    Text("CATEGORY").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                    HStack(spacing: 8) {
                        ForEach(EventCategory.allCases) { c in
                            SelectChip(title: c.title, isSelected: category == c, icon: c.icon) { category = c }
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("DATE & TIME").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(AppColors.textMuted)
                        DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden().datePickerStyle(.graphical).tint(AppColors.accentActive)
                            .padding(8).background(RoundedRectangle(cornerRadius: 14).fill(AppColors.cardAlt))
                    }
                    LabeledTextEditor(label: "Notes", text: $notes)
                    if let error = error { Text(error).font(.system(size: 13, weight: .semibold)).foregroundColor(AppColors.statusBad) }
                    PrimaryButton(title: "Add Event", icon: "checkmark") { save() }
                }
                .padding(18)
            }
            .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
            .navigationTitle("Add Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
            .onAppear { date = defaultDate }
        }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { error = "Please enter a title."; return }
        store.addEvent(CalendarEvent(title: title, date: date, category: category, notes: notes))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
