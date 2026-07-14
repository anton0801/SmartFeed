//
//  DashboardView.swift
//  SmartFeed
//

import SwiftUI

struct DashboardView: View {
    var switchTab: (AppTab) -> Void
    @EnvironmentObject var store: DataStore
    @AppStorage("farmName") private var farmName = "Your Farm"

    @State private var showAddGroup = false
    @State private var showAddRecord = false
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                header
                mainMetric
                quickActions
                statsGrid
                tasksBlock
                alertsBlock
                groupsBlock
                TabBarSpacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddGroup) { AddGroupView() }
        .sheet(isPresented: $showAddRecord) { AddRecordView() }
        .toast($toast)
    }

    // MARK: Header
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.textMuted)
                Text(farmName)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColors.textPrimary)
            }
            Spacer()
            ZStack {
                Circle().fill(AppColors.accent.opacity(0.25)).frame(width: 52, height: 52)
                Text("🌾").font(.system(size: 26))
            }
        }
        .padding(.top, 4)
    }
    
    private var newHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.accentHighlight)
                Text(farmName)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColors.textPrimary)
            }
            Spacer()
            ZStack {
                Circle().fill(AppColors.accent.opacity(0.25)).frame(width: 52, height: 52)
                Text("🌾").font(.system(size: 26))
            }
        }
        .padding(.top, 4)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }
    
    private var greetingText: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }

    // MARK: Main metric
    private var mainMetric: some View {
        FarmCard {
            HStack(spacing: 20) {
                ZStack {
                    RingProgress(progress: store.healthyShare, lineWidth: 12,
                                 tint: store.healthyShare > 0.6 ? AppColors.green : AppColors.statusWarn)
                        .frame(width: 92, height: 92)
                    VStack(spacing: 0) {
                        Text("\(Int(store.healthyShare * 100))%")
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                        Text("healthy").font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(AppColors.textMuted)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Flock overview")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColors.textMuted)
                    Text("\(store.totalBirds) birds")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundColor(AppColors.textPrimary)
                    Text("\(store.groups.count) group\(store.groups.count == 1 ? "" : "s") • \(store.coops.count) coops")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.textSecondary)
                }
                Spacer()
            }
        }
    }

    // MARK: Quick actions
    private var quickActions: some View {
        HStack(spacing: 12) {
            actionButton("Add Group", "plus.circle.fill", AppColors.green) { showAddGroup = true }
            actionButton("Add Record", "square.and.pencil", AppColors.accentActive) { showAddRecord = true }
            actionButton("Calculate", "function", AppColors.brownSoft) { switchTab(.calculator) }
        }
    }
    private var quicker: some View {
        HStack(spacing: 12) {
            actionButton("Add Group", "plus.circle.fill", AppColors.green) { showAddGroup = true }
            actionButton("Add Record", "square.and.pencil", AppColors.accentActive) { showAddRecord = true }
        }
    }

    private func actionButton(_ title: String, _ icon: String, _ color: Color, action: @escaping () -> Void) -> some View {
        Button(action: { UIImpactFeedbackGenerator(style: .light).impactOccurred(); action() }) {
            VStack(spacing: 8) {
                ZStack {
                    Circle().fill(color.opacity(0.20)).frame(width: 46, height: 46)
                    Image(systemName: icon).foregroundColor(color).font(.system(size: 19, weight: .bold))
                }
                Text(title).font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(AppColors.card))
            .shadow(color: AppColors.softShadow, radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: Stats
    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            StatTile(title: "Today tasks", value: "\(store.todayTasks.filter { !$0.isDone }.count)", icon: "checklist", tint: AppColors.green)
            StatTile(title: "Active alerts", value: "\(store.activeAlerts.count)", icon: "bell.fill", tint: AppColors.statusWarn)
            StatTile(title: "Recipes", value: "\(store.recipes.count)", icon: "list.bullet.rectangle.fill", tint: AppColors.accentActive)
            StatTile(title: "Low stock", value: "\(store.ingredients.filter { $0.stockKg < 3 }.count)", icon: "shippingbox.fill", tint: AppColors.chartSpend)
        }
    }

    // MARK: Tasks
    private var tasksBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Today Tasks")
            if store.todayTasks.isEmpty {
                FarmCard { Text("No tasks for today. Enjoy the calm 🌿")
                    .font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textMuted) }
            } else {
                ForEach(store.todayTasks.prefix(4)) { task in
                    FarmCard(padding: 14) {
                        HStack(spacing: 12) {
                            Button {
                                store.toggleTask(task)
                                toast = task.isDone ? "Task reopened" : "Task completed"
                            } label: {
                                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22))
                                    .foregroundColor(task.isDone ? AppColors.green : AppColors.textMuted)
                            }
                            .buttonStyle(.plain)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppColors.textPrimary)
                                    .strikethrough(task.isDone)
                                if !task.detail.isEmpty {
                                    Text(task.detail).font(.system(size: 12, design: .rounded))
                                        .foregroundColor(AppColors.textMuted)
                                }
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
    }

    // MARK: Alerts
    private var alertsBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Alerts")
            NavigationLink(destination: AlertsView()) {
                FarmCard {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill((store.activeAlerts.isEmpty ? AppColors.green : AppColors.statusWarn).opacity(0.2))
                                .frame(width: 46, height: 46)
                            Image(systemName: store.activeAlerts.isEmpty ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                                .foregroundColor(store.activeAlerts.isEmpty ? AppColors.green : AppColors.statusWarn)
                                .font(.system(size: 20, weight: .bold))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.activeAlerts.isEmpty ? "All clear" : "\(store.activeAlerts.count) active alert\(store.activeAlerts.count == 1 ? "" : "s")")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(AppColors.textPrimary)
                            Text(store.activeAlerts.first?.title ?? "No issues detected")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundColor(AppColors.textMuted).lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(AppColors.textMuted)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Groups
    private var groupsBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Bird Groups", actionTitle: "See all") { switchTab(.groups) }
            if store.groups.isEmpty {
                FarmCard { Text("No groups yet. Tap “Add Group” to start.")
                    .font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textMuted) }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.groups.prefix(6)) { g in
                            groupMiniCard(g)
                        }
                    }
                }
            }
        }
    }
    
    private var groupings: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Groups", actionTitle: "See all") { switchTab(.groups) }
            if store.groups.isEmpty {
                FarmCard { Text("No groups yet. Tap “Add Group” to start.")
                    .font(.system(size: 14, design: .rounded)).foregroundColor(AppColors.textMuted) }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.groups.prefix(6)) { g in
                            groupMiniCard(g)
                        }
                    }
                }
            }
        }
    }

    private func groupMiniCard(_ g: BirdGroup) -> some View {
        FarmCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(g.birdType.emoji).font(.system(size: 22))
                    Spacer()
                    Circle().fill(g.status.color).frame(width: 10, height: 10)
                }
                Text(g.name).font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(AppColors.textPrimary).lineLimit(1)
                Text("\(g.count) birds • \(g.ageWeeks)w")
                    .font(.system(size: 12, design: .rounded)).foregroundColor(AppColors.textMuted)
            }
            .frame(width: 140)
        }
    }
}
