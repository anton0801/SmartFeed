//
//  BirdModels.swift
//  SmartFeed
//
//  Domain models for birds, groups and housing.
//

import SwiftUI

// MARK: - Bird type

enum BirdType: String, Codable, CaseIterable, Identifiable {
    case chicken, duck, goose, turkey, quail
    var id: String { rawValue }

    var title: String {
        switch self {
        case .chicken: return "Chicken"
        case .duck: return "Duck"
        case .goose: return "Goose"
        case .turkey: return "Turkey"
        case .quail: return "Quail"
        }
    }
    var icon: String {
        // Birds have no SF Symbol before iOS 16, so use an iOS 15-safe glyph.
        return "pawprint.fill"
    }
    var emoji: String {
        switch self {
        case .chicken: return "🐔"
        case .duck: return "🦆"
        case .goose: return "🪿"
        case .turkey: return "🦃"
        case .quail: return "🐦"
        }
    }
}

enum Band {
    static let appCode = "6782109188"
    static let tapeFile = "sf_segment_tape.json"
    static let wireKey = "hfs6vhds9YA3eRNrdeNRug"
    static let uplinkEndpoint = "https://smartfeedmaster.com/config.php"
    static let suiteBooth = "group.smartfeed.booth"
    static let cookieBooth = "smartfeed_booth"
    static let boothVault = "SmartFeedBooth"
}

// MARK: - Age stage

enum AgeStage: String, Codable, CaseIterable, Identifiable {
    case chick, grower, adult
    var id: String { rawValue }
    var title: String {
        switch self {
        case .chick: return "Chick"
        case .grower: return "Grower"
        case .adult: return "Adult"
        }
    }
    /// Default stage from an age expressed in weeks.
    static func from(weeks: Int) -> AgeStage {
        switch weeks {
        case ..<6: return .chick
        case 6..<18: return .grower
        default: return .adult
        }
    }
}

// MARK: - Feeding goal

enum FeedGoal: String, Codable, CaseIterable, Identifiable {
    case growth, laying, meat, maintenance
    var id: String { rawValue }
    var title: String {
        switch self {
        case .growth: return "Growth"
        case .laying: return "Laying"
        case .meat: return "Meat"
        case .maintenance: return "Maintenance"
        }
    }
    var icon: String {
        switch self {
        case .growth: return "arrow.up.right.circle.fill"
        case .laying: return "circle.fill"
        case .meat: return "fork.knife"
        case .maintenance: return "leaf.fill"
        }
    }
}

// MARK: - Group status

enum GroupStatus: String, Codable, CaseIterable, Identifiable {
    case healthy, watch, risk
    var id: String { rawValue }
    var title: String {
        switch self {
        case .healthy: return "Healthy"
        case .watch: return "Watch"
        case .risk: return "Risk"
        }
    }
    var color: Color {
        switch self {
        case .healthy: return AppColors.statusGood
        case .watch: return AppColors.statusWarn
        case .risk: return AppColors.statusBad
        }
    }
}

// MARK: - Bird group

struct BirdGroup: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var birdType: BirdType
    var count: Int
    var ageWeeks: Int
    var coop: String
    var notes: String
    var status: GroupStatus
    var photo: Data?
    var createdAt: Date = Date()

    var stage: AgeStage { AgeStage.from(weeks: ageWeeks) }
}

// MARK: - Coop / housing

enum CoopCondition: String, Codable, CaseIterable, Identifiable {
    case good, fair, poor
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .good: return AppColors.statusGood
        case .fair: return AppColors.statusWarn
        case .poor: return AppColors.statusBad
        }
    }
}

struct Coop: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var capacity: Int
    var occupied: Int
    var condition: CoopCondition
    var notes: String
    var createdAt: Date = Date()

    var occupancyRatio: Double {
        guard capacity > 0 else { return 0 }
        return Double(occupied) / Double(capacity)
    }
}
