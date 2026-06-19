//
//  CareModels.swift
//  SmartFeed
//
//  Records, tasks, events, alerts, recommendations, notes, expenses, history.
//

import SwiftUI

// MARK: - Care record

enum RecordCategory: String, Codable, CaseIterable, Identifiable {
    case feeding, eggs, weight, water, health, cleaning, other
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var unit: String {
        switch self {
        case .feeding: return "kg"
        case .eggs: return "pcs"
        case .weight: return "g"
        case .water: return "L"
        case .health, .cleaning, .other: return ""
        }
    }
    var icon: String {
        switch self {
        case .feeding: return "fork.knife"
        case .eggs: return "circle.fill"
        case .weight: return "scalemass.fill"
        case .water: return "drop.fill"
        case .health: return "cross.case.fill"
        case .cleaning: return "sparkles"
        case .other: return "square.grid.2x2.fill"
        }
    }
    var color: Color {
        switch self {
        case .feeding: return AppColors.accent
        case .eggs: return AppColors.brownSoft
        case .weight: return AppColors.textSecondary
        case .water: return Color(hex: "#38BDF8")
        case .health: return AppColors.green
        case .cleaning: return AppColors.greenSoft
        case .other: return AppColors.textMuted
        }
    }
}

struct CareRecord: Identifiable, Codable, Equatable {
    var id = UUID()
    var groupId: UUID?
    var date: Date
    var value: Double
    var category: RecordCategory
    var notes: String
    var photo: Data?
    var createdAt: Date = Date()
}

// MARK: - Task

struct CareTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var detail: String
    var dueDate: Date?
    var isDone: Bool
    var groupId: UUID?
    var createdAt: Date = Date()
}

// MARK: - Calendar event

enum EventCategory: String, Codable, CaseIterable, Identifiable {
    case care, feeding, treatment, transport
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .care: return "heart.fill"
        case .feeding: return "fork.knife"
        case .treatment: return "cross.case.fill"
        case .transport: return "shippingbox.fill"
        }
    }
    var color: Color {
        switch self {
        case .care: return AppColors.green
        case .feeding: return AppColors.accent
        case .treatment: return AppColors.statusBad
        case .transport: return AppColors.brownSoft
        }
    }
}

struct CalendarEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var date: Date
    var category: EventCategory
    var notes: String
    var createdAt: Date = Date()
}

// MARK: - Alert

enum AlertSeverity: String, Codable {
    case info, warning, critical
    var color: Color {
        switch self {
        case .info: return AppColors.statusGood
        case .warning: return AppColors.statusWarn
        case .critical: return AppColors.statusBad
        }
    }
    var icon: String {
        switch self {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        }
    }
}

struct AlertItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var message: String
    var severity: AlertSeverity
    var createdAt: Date = Date()
    var isResolved: Bool = false
    var snoozedUntil: Date?

    var isActive: Bool {
        if isResolved { return false }
        if let snoozedUntil = snoozedUntil, snoozedUntil > Date() { return false }
        return true
    }
}

// MARK: - Recommendation

struct Recommendation: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var detail: String
    var icon: String
    var isSaved: Bool = false
    var createdAt: Date = Date()
}

// MARK: - Note

struct Note: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var body: String
    var photo: Data?
    var groupId: UUID?
    var createdAt: Date = Date()
}

// MARK: - Expense

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case feed, medicine, transport, equipment, other
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .feed: return "leaf.fill"
        case .medicine: return "cross.case.fill"
        case .transport: return "car.fill"
        case .equipment: return "wrench.and.screwdriver.fill"
        case .other: return "tag.fill"
        }
    }
    var color: Color {
        switch self {
        case .feed: return AppColors.accent
        case .medicine: return AppColors.statusBad
        case .transport: return AppColors.chartSpend
        case .equipment: return AppColors.textSecondary
        case .other: return AppColors.textMuted
        }
    }
}

struct Expense: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var amount: Double
    var category: ExpenseCategory
    var date: Date
    var notes: String
    var createdAt: Date = Date()
}

// MARK: - History

enum HistoryAction: String, Codable {
    case created, updated, completed, deleted
    var icon: String {
        switch self {
        case .created: return "plus.circle.fill"
        case .updated: return "pencil.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .deleted: return "trash.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .created: return AppColors.green
        case .updated: return AppColors.accent
        case .completed: return AppColors.greenActive
        case .deleted: return AppColors.statusBad
        }
    }
}

struct HistoryEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var action: HistoryAction
    var entity: String
    var detail: String
    var date: Date = Date()
}
