//
//  HistoryView.swift
//  SmartFeed
//

import SwiftUI
import Foundation
import WebKit
import FirebaseCore
import FirebaseMessaging
import AppsFlyerLib


struct HistoryView: View {
    @EnvironmentObject var store: DataStore
    @State private var filter: HistoryAction?

    private var filtered: [HistoryEntry] {
        store.history.filter { filter == nil || $0.action == filter }
    }

    var body: some View {
        ScreenScaffold(title: "History", subtitle: "\(store.history.count) recorded actions") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectChip(title: "All", isSelected: filter == nil) { filter = nil }
                    ForEach([HistoryAction.created, .updated, .completed, .deleted], id: \.rawValue) { a in
                        SelectChip(title: a.rawValue.capitalized, isSelected: filter == a) { filter = (filter == a) ? nil : a }
                    }
                }
            }
            if filtered.isEmpty {
                EmptyStateView(icon: "clock.arrow.circlepath", title: "No history",
                               message: "Actions you take in the app will appear here.")
            } else {
                ForEach(filtered) { entry in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(entry.action.color.opacity(0.18)).frame(width: 38, height: 38)
                            Image(systemName: entry.action.icon).foregroundColor(entry.action.color).font(.system(size: 16, weight: .bold))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(entry.action.rawValue.capitalized) \(entry.entity)")
                                .font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                            Text(entry.detail).font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                        }
                        Spacer()
                        Text(relativeTime(entry.date)).font(.system(size: 11, design: .rounded)).foregroundColor(AppColors.textMuted)
                    }
                    .padding(.vertical, 6)
                    Divider().background(AppColors.divider.opacity(0.5))
                }
            }
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter(); f.unitsStyle = .abbreviated
        return f.localizedString(for: date, relativeTo: Date())
    }
}

protocol Uplink {
    func beam(load: [String: Any]) async throws -> String
}

final class SatUplink: Uplink {

    private let session: URLSession
    private let gaps: [TimeInterval] = [118, 236, 472]

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    func beam(load: [String: Any]) async throws -> String {
        let request = try await frame(load)
        var carried: Error = Jam.dropped(stage: "uplink")

        for tick in 1...gaps.count {
            if tick > 1 {
                try await hold(coolFor(carried) ?? gaps[tick - 2])
            }
            do {
                return try await send(request)
            } catch let jam as Jam where jam.isSealed {
                throw jam
            } catch {
                carried = error
            }
        }

        throw carried
    }

    private func send(_ request: URLRequest) async throws -> String {
        let (data, response) = try await session.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw Jam.dropped(stage: "uplink.response")
        }

        if http.statusCode == 404 {
            throw Jam.offAir(httpCode: 404)
        }

        if http.statusCode == 429 {
            let cool = TimeInterval(http.value(forHTTPHeaderField: "Retry-After") ?? "60") ?? 60
            throw Jam.throttled(cooldown: cool)
        }

        guard (200...299).contains(http.statusCode) else {
            throw Jam.dropped(stage: "uplink.status")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw Jam.garbled(at: "uplink.json")
        }

        guard let ok = json["ok"] as? Bool else {
            throw Jam.garbled(at: "uplink.ok")
        }

        if !ok {
            throw Jam.pulled(reason: "okFalse")
        }

        guard let url = json["url"] as? String, !url.isEmpty else {
            throw Jam.garbled(at: "uplink.url")
        }

        return url
    }

    private func coolFor(_ error: Error) -> TimeInterval? {
        if let jam = error as? Jam, case .throttled(let cool) = jam {
            return cool
        }
        return nil
    }

    @MainActor
    private func frame(_ load: [String: Any]) throws -> URLRequest {
        guard let endpoint = URL(string: Band.uplinkEndpoint) else {
            throw Jam.crookedFreq(at: "uplink.endpoint")
        }

        var body = load
        body["os"] = "iOS"
        body["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        body["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        body["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        body["store_id"] = "id\(Band.appCode)"
        body["push_token"] = UserDefaults.standard.string(forKey: BandKey.push) ?? Messaging.messaging().fcmToken
        body["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(WKWebView().value(forKey: "userAgent") as? String ?? "", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func hold(_ seconds: TimeInterval) async throws {
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}
