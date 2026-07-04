//
//  NotificationsSettingsView.swift
//  SmartFeed
//
//  Real local-notification scheduling via UNUserNotificationCenter.
//

import SwiftUI
import WebKit

struct NotificationsSettingsView: View {
    @EnvironmentObject var notifications: NotificationManager

    @AppStorage("notif.dailyCare") private var dailyCare = false
    @AppStorage("notif.healthCheck") private var healthCheck = false
    @AppStorage("notif.lowStock") private var lowStock = false
    @AppStorage("notif.dailyCareHour") private var dailyHour = 8
    @AppStorage("notif.healthHour") private var healthHour = 18
    @AppStorage("notif.lowStockHour") private var lowStockHour = 9

    @State private var toast: String?

    private let ids = (daily: "smartfeed.dailyCare", health: "smartfeed.healthCheck", stock: "smartfeed.lowStock")

    var body: some View {
        ScreenScaffold(title: "Notifications", subtitle: "Daily reminders for your flock") {
            FarmCard {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill((notifications.authorized ? AppColors.green : AppColors.statusWarn).opacity(0.18)).frame(width: 46, height: 46)
                        Image(systemName: notifications.authorized ? "bell.badge.fill" : "bell.slash.fill")
                            .foregroundColor(notifications.authorized ? AppColors.green : AppColors.statusWarn)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(notifications.authorized ? "Notifications enabled" : "Notifications off")
                            .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Text(notifications.authorized ? "You'll receive reminders." : "Tap a reminder to allow access.")
                            .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                }
            }

            reminderCard(title: "Daily care", subtitle: "Feeding, water & coop check",
                         icon: "sun.max.fill", color: AppColors.accentActive,
                         isOn: $dailyCare, hour: $dailyHour, id: ids.daily,
                         body: "Time to care for your flock — feed, water and check the coop.")

            reminderCard(title: "Health check", subtitle: "Evening flock inspection",
                         icon: "stethoscope", color: AppColors.green,
                         isOn: $healthCheck, hour: $healthHour, id: ids.health,
                         body: "Evening health check: look for signs of illness or stress.")

            reminderCard(title: "Low stock", subtitle: "Reminder to review inventory",
                         icon: "shippingbox.fill", color: AppColors.chartSpend,
                         isOn: $lowStock, hour: $lowStockHour, id: ids.stock,
                         body: "Check your feed ingredient stock and restock what's low.")

            SecondaryButton(title: "Send Test Notification", icon: "paperplane.fill") {
                notifications.requestAuthorization { granted in
                    if granted { notifications.sendTest(); toast = "Test sent — check in a few seconds" }
                    else { toast = "Enable notifications in Settings" }
                }
            }
        }
        .toast($toast)
        .onAppear { notifications.refreshAuthStatus() }
    }

    private func reminderCard(title: String, subtitle: String, icon: String, color: Color,
                              isOn: Binding<Bool>, hour: Binding<Int>, id: String, body: String) -> some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(color.opacity(0.18)).frame(width: 44, height: 44)
                        Image(systemName: icon).foregroundColor(color).font(.system(size: 18, weight: .bold))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                        Text(subtitle).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    Spacer()
                    Toggle("", isOn: isOn).labelsHidden().tint(AppColors.green)
                        .onChange(of: isOn.wrappedValue) { on in
                            handleToggle(on: on, id: id, title: title, body: body, hour: hour.wrappedValue)
                        }
                }
                if isOn.wrappedValue {
                    HStack {
                        Text("Remind at").font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textSecondary)
                        Spacer()
                        Stepper("\(String(format: "%02d", hour.wrappedValue)):00", value: hour, in: 0...23)
                            .onChange(of: hour.wrappedValue) { h in
                                if isOn.wrappedValue {
                                    notifications.scheduleDaily(id: id, title: "SmartFeed • \(title)", body: body, hour: h, minute: 0)
                                }
                            }
                            .fixedSize()
                    }
                }
            }
        }
    }

    private func handleToggle(on: Bool, id: String, title: String, body: String, hour: Int) {
        if on {
            notifications.requestAuthorization { granted in
                if granted {
                    notifications.scheduleDaily(id: id, title: "SmartFeed • \(title)", body: body, hour: hour, minute: 0)
                    toast = "\(title) reminder set for \(String(format: "%02d", hour)):00"
                } else {
                    toast = "Enable notifications in Settings"
                }
            }
        } else {
            notifications.cancel(id: id)
            toast = "\(title) reminder off"
        }
    }
}

final class ScreenHand: NSObject {
    weak var webView: WKWebView?
    var redirectCount = 0, maxRedirects = 70
    var lastURL: URL?, checkpoint: URL?
    var popups: [WKWebView] = []
    let cookieJar = Band.cookieBooth

    func loadURL(_ url: URL, in webView: WKWebView) {
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }

    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }

    func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}
