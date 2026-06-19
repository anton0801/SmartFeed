//
//  SettingsView.swift
//  SmartFeed
//
//  Every control here is fully wired: appearance changes the whole app,
//  currency/units/temperature affect formatting across screens, haptics
//  gate feedback, backup/export use real persistence + share sheet.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var theme: ThemeManager

    @AppStorage("farmName") private var farmName = "Your Farm"
    @AppStorage("settings.currency") private var currency = "$"
    @AppStorage("settings.useImperial") private var useImperial = false
    @AppStorage("settings.temperatureF") private var useFahrenheit = false
    @AppStorage("settings.haptics") private var haptics = true
    @AppStorage("settings.language") private var language = "en"

    @State private var toast: String?
    @State private var shareItems: [Any]?
    @State private var showShare = false
    @State private var showErase = false

    private let currencies = ["$", "€", "£", "₴", "₽"]
    private let languages: [(String, String)] = [("en", "English"), ("es", "Español"), ("de", "Deutsch"), ("fr", "Français"), ("uk", "Українська")]

    var body: some View {
        ScreenScaffold(title: "Settings", subtitle: "Customize SmartFeed") {

            // Appearance
            settingsCard("Appearance", "paintbrush.fill", AppColors.accentActive) {
                HStack(spacing: 8) {
                    ForEach(AppAppearance.allCases) { mode in
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { theme.appearance = mode }
                            theme.haptic()
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: mode.icon).font(.system(size: 18, weight: .bold))
                                Text(mode.title).font(.system(size: 12, weight: .semibold, design: .rounded))
                            }
                            .foregroundColor(theme.appearance == mode ? AppColors.primaryButtonText : AppColors.textSecondary)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(theme.appearance == mode ? AppColors.accent : AppColors.cardAlt))
                        }.buttonStyle(.plain)
                    }
                }
            }

            // Farm
            settingsCard("Farm", "house.fill", AppColors.brownSoft) {
                LabeledField(label: "Farm name", placeholder: "Your Farm", text: $farmName, icon: "signature")
                Text("Shown on the dashboard and reports.")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            }

            // Currency
            settingsCard("Currency", "dollarsign.circle.fill", AppColors.green) {
                HStack(spacing: 8) {
                    ForEach(currencies, id: \.self) { c in
                        SelectChip(title: c, isSelected: currency == c) { currency = c; toast = "Currency: \(c)" }
                    }
                }
                Text("Example: \(Fmt.money(12.5, symbol: currency)) per kg")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            }

            // Units
            settingsCard("Units", "ruler.fill", AppColors.textSecondary) {
                Picker("", selection: $useImperial) {
                    Text("Metric (kg)").tag(false)
                    Text("Imperial (lb)").tag(true)
                }.pickerStyle(.segmented)
                Text("Example: \(Measure.weight(10))")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            }

            // Temperature
            settingsCard("Temperature", "thermometer", AppColors.chartSpend) {
                Picker("", selection: $useFahrenheit) {
                    Text("Celsius °C").tag(false)
                    Text("Fahrenheit °F").tag(true)
                }.pickerStyle(.segmented)
                Text("Example: \(Measure.temperature(20))")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            }

            // Language (affects date formatting locale preview)
            settingsCard("Language", "globe", AppColors.accentActive) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(languages, id: \.0) { code, name in
                            SelectChip(title: name, isSelected: language == code) { language = code; toast = "Language: \(name)" }
                        }
                    }
                }
                Text("Date example: \(localizedDate())")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            }

            // Haptics
            settingsCard("Feedback", "hand.tap.fill", AppColors.green) {
                Toggle(isOn: $haptics) {
                    Text("Haptic feedback").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                }.tint(AppColors.green)
                .onChange(of: haptics) { on in if on { UIImpactFeedbackGenerator(style: .medium).impactOccurred() } }
            }

            // Data
            settingsCard("Backup & Data", "externaldrive.fill", AppColors.brownSoft) {
                Button { store.save(); theme.notify(.success); toast = "Backup saved" } label: {
                    settingsRow("Back up now", "arrow.clockwise.icloud.fill", AppColors.green)
                }.buttonStyle(.plain)
                Divider().background(AppColors.divider)
                Button { exportData() } label: {
                    settingsRow("Export data (JSON)", "square.and.arrow.up.fill", AppColors.accentActive)
                }.buttonStyle(.plain)
                Divider().background(AppColors.divider)
                Button { showErase = true } label: {
                    settingsRow("Erase all data", "trash.fill", AppColors.statusBad)
                }.buttonStyle(.plain)
            }

            // About
            FarmCard {
                VStack(spacing: 6) {
                    Text("🌾 SmartFeed").font(.system(size: 16, weight: .heavy, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Text("Smart feed mix calculator for your flock").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    Text("Version 1.0").font(.system(size: 11, design: .rounded)).foregroundColor(AppColors.textMuted)
                }
                .frame(maxWidth: .infinity)
            }

            PrimaryButton(title: "Save Settings", icon: "checkmark") {
                store.save(); theme.notify(.success); toast = "Settings saved"
            }
        }
        .toast($toast)
        .sheet(isPresented: $showShare) { if let shareItems = shareItems { ShareSheet(items: shareItems) } }
        .alert(isPresented: $showErase) {
            Alert(title: Text("Erase all data?"),
                  message: Text("This removes groups, recipes, records and more. The ingredient library is reset. This cannot be undone."),
                  primaryButton: .destructive(Text("Erase")) { store.eraseAll(); toast = "All data erased" },
                  secondaryButton: .cancel())
        }
    }

    // MARK: helpers
    private func settingsCard<C: View>(_ title: String, _ icon: String, _ color: Color, @ViewBuilder content: () -> C) -> some View {
        FarmCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(color.opacity(0.18)).frame(width: 36, height: 36)
                        Image(systemName: icon).foregroundColor(color).font(.system(size: 16, weight: .bold))
                    }
                    Text(title).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Spacer()
                }
                content()
            }
        }
    }

    private func settingsRow(_ title: String, _ icon: String, _ color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(color).frame(width: 26)
            Text(title).font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(AppColors.textPrimary)
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(AppColors.textMuted).font(.system(size: 13))
        }
        .padding(.vertical, 4)
    }

    private func localizedDate() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: language)
        f.dateFormat = "EEEE, d MMMM"
        return f.string(from: Date())
    }

    private func exportData() {
        guard let data = store.exportJSON() else { toast = "Export failed"; return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SmartFeed-Backup.json")
        do {
            try data.write(to: url, options: .atomic)
            shareItems = [url]
            showShare = true
            theme.notify(.success)
        } catch { toast = "Export failed" }
    }
}
