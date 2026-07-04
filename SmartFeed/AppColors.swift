//
//  AppColors.swift
//  SmartFeed
//
//  Central color system. Semantic colors are defined as dynamic UIColors so
//  that switching the app's color scheme (light/dark/system) re-resolves them
//  automatically across the entire UI.
//

import SwiftUI
import UIKit
import AppsFlyerLib
import Firebase
import FirebaseCore
import Combine

// MARK: - Hex helpers

extension UIColor {
    convenience init(hex: String) {
        var clean = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if clean.hasPrefix("#") { clean.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&rgb)
        let r, g, b, a: CGFloat
        if clean.count == 8 {
            r = CGFloat((rgb & 0xFF000000) >> 24) / 255
            g = CGFloat((rgb & 0x00FF0000) >> 16) / 255
            b = CGFloat((rgb & 0x0000FF00) >> 8) / 255
            a = CGFloat(rgb & 0x000000FF) / 255
        } else {
            r = CGFloat((rgb & 0xFF0000) >> 16) / 255
            g = CGFloat((rgb & 0x00FF00) >> 8) / 255
            b = CGFloat(rgb & 0x0000FF) / 255
            a = 1
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }

    /// Resolves to `light` in light mode and `dark` in dark mode.
    static func dynamic(light: String, dark: String) -> UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

final class Rigger {

    private let host: AppDelegate

    init(host: AppDelegate) {
        self.host = host
    }

    @discardableResult
    func heat() -> Rigger {
        FirebaseApp.configure()
        return self
    }

    @discardableResult
    func track() -> Rigger {
        let sdk = AppsFlyerLib.shared()
        sdk.appsFlyerDevKey = Band.wireKey
        sdk.appleAppID = Band.appCode
        sdk.delegate = host
        sdk.deepLinkDelegate = host
        sdk.isDebug = false
        return self
    }

    @discardableResult
    func signal() -> Rigger {
        Messaging.messaging().delegate = host
        UIApplication.shared.registerForRemoteNotifications()
        return self
    }

    @discardableResult
    func watch() -> Rigger {
        UNUserNotificationCenter.current().delegate = host
        return self
    }
}


extension Color {
    init(hex: String) { self.init(UIColor(hex: hex)) }
}

// MARK: - App palette

enum AppColors {

    // Backgrounds
    static let background = Color(UIColor.dynamic(light: "#FFFBEB", dark: "#16140F"))
    static let backgroundSecondary = Color(UIColor.dynamic(light: "#FEF3C7", dark: "#211D15"))
    static let backgroundFarm = Color(UIColor.dynamic(light: "#FFF7ED", dark: "#1C1912"))

    // Cards
    static let card = Color(UIColor.dynamic(light: "#FFFFFF", dark: "#2A251C"))
    static let cardAlt = Color(UIColor.dynamic(light: "#FFF7ED", dark: "#332C20"))

    // Dividers
    static let divider = Color(UIColor.dynamic(light: "#FDE68A", dark: "#4A3F29"))
    static let dividerStrong = Color(UIColor.dynamic(light: "#FCD34D", dark: "#5C4E32"))

    // Yellow accent (grain / feed / warm)
    static let accent = Color(hex: "#FACC15")
    static let accentActive = Color(hex: "#EAB308")
    static let accentHighlight = Color(hex: "#FDE047")

    // Green accent (health / good)
    static let green = Color(hex: "#22C55E")
    static let greenActive = Color(hex: "#16A34A")
    static let greenSoft = Color(hex: "#4ADE80")

    // Brown accent (earth / structure)
    static let brown = Color(hex: "#92400E")
    static let brownDeep = Color(hex: "#78350F")
    static let brownSoft = Color(hex: "#D97706")

    // Status
    static let statusGood = Color(hex: "#22C55E")
    static let statusWarn = Color(hex: "#FACC15")
    static let statusBad = Color(hex: "#EF4444")

    // Chart
    static let chartNorm = Color(hex: "#22C55E")
    static let chartActive = Color(hex: "#FACC15")
    static let chartSpend = Color(hex: "#F97316")
    static let chartProblem = Color(hex: "#EF4444")

    // Text (adaptive for dark mode legibility)
    static let textPrimary = Color(UIColor.dynamic(light: "#78350F", dark: "#FBE9CC"))
    static let textSecondary = Color(UIColor.dynamic(light: "#92400E", dark: "#E0BE8E"))
    static let textMuted = Color(UIColor.dynamic(light: "#A16207", dark: "#B58A4E"))

    // Buttons
    static let primaryButtonBg = Color(hex: "#FACC15")
    static let primaryButtonText = Color(hex: "#92400E")
    static let secondaryButtonBg = Color(UIColor.dynamic(light: "#FFF7ED", dark: "#332C20"))
    static let secondaryButtonText = Color(UIColor.dynamic(light: "#92400E", dark: "#E0BE8E"))

    // Effects
    static let yellowGlow = Color(red: 250/255, green: 204/255, blue: 21/255, opacity: 0.30)
    static let greenGlow = Color(red: 34/255, green: 197/255, blue: 94/255, opacity: 0.25)
    static let softShadow = Color.black.opacity(0.08)

    // Gradients
    static var feedGradient: LinearGradient {
        LinearGradient(colors: [accentHighlight, accent, accentActive],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var healthGradient: LinearGradient {
        LinearGradient(colors: [greenSoft, green, greenActive],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var warmBackgroundGradient: LinearGradient {
        LinearGradient(colors: [background, backgroundFarm, backgroundSecondary],
                       startPoint: .top, endPoint: .bottom)
    }
    static var splashGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: "#FEF3C7"), Color(hex: "#FDE68A"), Color(hex: "#FACC15")],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension Notification.Name {
    static let copyIn = Notification.Name("ConversionDataReceived")
    static let wiresIn = Notification.Name("deeplink_values")
    static let boothWake = Notification.Name("LoadTempURL")
}
