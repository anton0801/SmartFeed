//
//  ReportsView.swift
//  SmartFeed
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var store: DataStore
    @AppStorage("farmName") private var farmName = "Your Farm"
    @State private var shareItems: [Any]?
    @State private var showShare = false

    private let cal = Calendar.current

    // Weekly trend: total record values for the last 7 days
    private var weeklyValues: [Double] {
        (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: Date())!
            return store.records.filter { cal.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.value }
        }
    }
    private var weekLabels: [String] {
        let f = DateFormatter(); f.dateFormat = "EEE"
        return (0..<7).reversed().map { f.string(from: cal.date(byAdding: .day, value: -$0, to: Date())!) }
    }
    private var groupBars: [BarChartData] {
        store.groups.prefix(6).map { BarChartData(label: String($0.name.prefix(5)), value: Double($0.count), color: AppColors.accentActive) }
    }
    private var riskBars: [BarChartData] {
        GroupStatus.allCases.map { s in
            BarChartData(label: s.title, value: Double(store.groups.filter { $0.status == s }.count), color: s.color)
        }
    }

    var body: some View {
        ScreenScaffold(title: "Reports", subtitle: "Analytics for \(farmName)") {
            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Weekly Activity Trend").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Text("Sum of logged record values per day").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    LineTrendChart(values: weeklyValues, color: AppColors.green)
                    HStack {
                        ForEach(weekLabels, id: \.self) { l in
                            Text(l).font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundColor(AppColors.textMuted).frame(maxWidth: .infinity)
                        }
                    }
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Group Comparison").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Text("Bird count per group").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    if groupBars.isEmpty {
                        Text("No groups yet.").font(.system(size: 13, design: .rounded)).foregroundColor(AppColors.textMuted)
                    } else {
                        SimpleBarChart(data: groupBars)
                    }
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Risk Level").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    Text("Groups by health status").font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
                    SimpleBarChart(data: riskBars, height: 120)
                }
            }

            FarmCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Summary").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
                    summaryRow("Total birds", "\(store.totalBirds)")
                    summaryRow("Groups", "\(store.groups.count)")
                    summaryRow("Recipes saved", "\(store.recipes.count)")
                    summaryRow("Total expenses", Fmt.money(store.totalExpenses))
                    summaryRow("Active alerts", "\(store.activeAlerts.count)")
                }
            }

            PrimaryButton(title: "Export PDF", icon: "doc.fill") { exportPDF() }
            SecondaryButton(title: "Share Summary", icon: "square.and.arrow.up") { shareSummary() }
        }
        .sheet(isPresented: $showShare) {
            if let shareItems = shareItems { ShareSheet(items: shareItems) }
        }
    }

    private func summaryRow(_ l: String, _ v: String) -> some View {
        HStack {
            Text(l).font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textSecondary)
            Spacer()
            Text(v).font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(AppColors.textPrimary)
        }
    }

    private func exportPDF() {
        var sections: [(String, [String])] = []
        sections.append(("Overview", [
            "Farm: \(farmName)",
            "Total birds: \(store.totalBirds)",
            "Groups: \(store.groups.count)",
            "Coops: \(store.coops.count)",
            "Healthy share: \(Int(store.healthyShare * 100))%"
        ]))
        sections.append(("Bird Groups", store.groups.map {
            "\($0.name) — \($0.birdType.title), \($0.count) birds, \($0.ageWeeks)w, \($0.status.title)"
        }))
        sections.append(("Recipes", store.recipes.isEmpty ? ["No recipes saved."] : store.recipes.map {
            let r = store.mixResult(components: $0.components, birdType: $0.birdType, goal: $0.goal, stage: $0.stage)
            return "\($0.name) — score \(r.balanceScore), \(Fmt.money(r.totalCost))"
        }))
        sections.append(("Expenses", [
            "Total: \(Fmt.money(store.totalExpenses))"
        ] + ExpenseCategory.allCases.compactMap {
            let a = store.expenses(in: $0); return a > 0 ? "\($0.title): \(Fmt.money(a))" : nil
        }))
        sections.append(("Alerts", store.activeAlerts.isEmpty ? ["No active alerts."] : store.activeAlerts.map { $0.title }))

        if let url = PDFReportBuilder.build(title: "SmartFeed Report", sections: sections) {
            shareItems = [url]
            showShare = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func shareSummary() {
        let text = """
        SmartFeed Report — \(farmName)
        Birds: \(store.totalBirds) across \(store.groups.count) groups
        Recipes: \(store.recipes.count)
        Expenses: \(Fmt.money(store.totalExpenses))
        Active alerts: \(store.activeAlerts.count)
        """
        shareItems = [text]
        showShare = true
    }
}
