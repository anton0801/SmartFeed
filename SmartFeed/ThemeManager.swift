//
//  ThemeManager.swift
//  SmartFeed
//
//  App-wide appearance + lightweight preferences shared via @EnvironmentObject.
//

import SwiftUI
import UIKit

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

final class ThemeManager: ObservableObject {
    @Published var appearance: AppAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    private enum Keys { static let appearance = "settings.appearance" }

    init() {
        let raw = UserDefaults.standard.string(forKey: Keys.appearance) ?? AppAppearance.system.rawValue
        self.appearance = AppAppearance(rawValue: raw) ?? .system
    }

    var colorScheme: ColorScheme? { appearance.colorScheme }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        Haptics.impact(style)
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        Haptics.notify(type)
    }
}

// MARK: - Global preferences (read anywhere, persisted via UserDefaults)

enum AppPrefs {
    static var currencySymbol: String { UserDefaults.standard.string(forKey: "settings.currency") ?? "$" }
    static var useImperial: Bool { UserDefaults.standard.bool(forKey: "settings.useImperial") }
    static var hapticsEnabled: Bool {
        if UserDefaults.standard.object(forKey: "settings.haptics") == nil { return true }
        return UserDefaults.standard.bool(forKey: "settings.haptics")
    }
    static var useFahrenheit: Bool { UserDefaults.standard.bool(forKey: "settings.temperatureF") }
}

/// Haptics gated by the user's Settings toggle.
enum Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard AppPrefs.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard AppPrefs.hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

/// Unit-aware measurement formatting (Metric / Imperial).
enum Measure {
    static var weightUnit: String { AppPrefs.useImperial ? "lb" : "kg" }
    static func weight(_ kg: Double) -> String {
        if AppPrefs.useImperial { return String(format: "%.1f lb", kg * 2.20462) }
        return "\(Fmt.short(kg)) kg"
    }
    static func temperature(_ celsius: Double) -> String {
        if AppPrefs.useFahrenheit { return String(format: "%.0f°F", celsius * 9/5 + 32) }
        return String(format: "%.0f°C", celsius)
    }
}
