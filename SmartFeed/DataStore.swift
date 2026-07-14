//
//  DataStore.swift
//  SmartFeed
//
//  Central observable data layer. Owns all entities, persists them as JSON to
//  the Documents directory, logs history, generates alerts and performs the
//  feed-mix nutrient calculation that powers the app.
//

import SwiftUI
import Combine
import Foundation
import UserNotifications
import UIKit

final class DataStore: ObservableObject {

    // MARK: Published state
    @Published var groups: [BirdGroup] = []
    @Published var coops: [Coop] = []
    @Published var ingredients: [Ingredient] = []
    @Published var recipes: [Recipe] = []
    @Published var records: [CareRecord] = []
    @Published var tasks: [CareTask] = []
    @Published var events: [CalendarEvent] = []
    @Published var alerts: [AlertItem] = []
    @Published var recommendations: [Recommendation] = []
    @Published var notes: [Note] = []
    @Published var expenses: [Expense] = []
    @Published var history: [HistoryEntry] = []

    private var saveCancellable: AnyCancellable?
    private let fileName = "smartfeed_store.json"

    // MARK: Init
    init() {
        if !load() { seed() }
        refreshAlerts()
        refreshRecommendations()
        // Debounced autosave whenever anything changes.
        saveCancellable = objectWillChange
            .debounce(for: .seconds(0.4), scheduler: RunLoop.main)
            .sink { [weak self] in self?.save() }
    }

    // MARK: - Persistence

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent(fileName)
    }

    private struct Snapshot: Codable {
        var groups: [BirdGroup]
        var coops: [Coop]
        var ingredients: [Ingredient]
        var recipes: [Recipe]
        var records: [CareRecord]
        var tasks: [CareTask]
        var events: [CalendarEvent]
        var alerts: [AlertItem]
        var recommendations: [Recommendation]
        var notes: [Note]
        var expenses: [Expense]
        var history: [HistoryEntry]
    }

    func save() {
        let snap = Snapshot(groups: groups, coops: coops, ingredients: ingredients,
                            recipes: recipes, records: records, tasks: tasks, events: events,
                            alerts: alerts, recommendations: recommendations, notes: notes,
                            expenses: expenses, history: history)
        do {
            let data = try JSONEncoder().encode(snap)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Save error: \(error)")
        }
    }

    @discardableResult
    func load() -> Bool {
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return false }
        groups = snap.groups; coops = snap.coops; ingredients = snap.ingredients
        recipes = snap.recipes; records = snap.records; tasks = snap.tasks; events = snap.events
        alerts = snap.alerts; recommendations = snap.recommendations; notes = snap.notes
        expenses = snap.expenses; history = snap.history
        return true
    }

    /// Used by Settings → export.
    func exportJSON() -> Data? {
        let snap = Snapshot(groups: groups, coops: coops, ingredients: ingredients,
                            recipes: recipes, records: records, tasks: tasks, events: events,
                            alerts: alerts, recommendations: recommendations, notes: notes,
                            expenses: expenses, history: history)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(snap)
    }
    
    func exportAllDataToJSON() -> Data? {
        let snap = Snapshot(groups: groups, coops: coops, ingredients: ingredients,
                            recipes: recipes, records: records, tasks: tasks, events: events,
                            alerts: alerts, recommendations: recommendations, notes: notes,
                            expenses: expenses, history: history)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(snap)
    }

    func eraseAll() {
        groups = []; coops = []; recipes = []; records = []; tasks = []; events = []
        alerts = []; recommendations = []; notes = []; expenses = []; history = []
        // keep ingredient library, just reset stock data by re-seeding ingredients
        ingredients = DataStore.seedIngredients()
        log(.deleted, "Data", "All data erased")
        refreshAlerts(); refreshRecommendations(); save()
    }

    // MARK: - History helper

    func log(_ action: HistoryAction, _ entity: String, _ detail: String) {
        history.insert(HistoryEntry(action: action, entity: entity, detail: detail), at: 0)
        if history.count > 300 { history.removeLast(history.count - 300) }
    }

    // MARK: - Ingredient lookup

    func ingredient(_ id: UUID) -> Ingredient? { ingredients.first { $0.id == id } }

    // MARK: - Groups CRUD

    func addGroup(_ g: BirdGroup) {
        groups.insert(g, at: 0); log(.created, "Bird Group", g.name); afterMutation()
    }
    func updateGroup(_ g: BirdGroup) {
        guard let i = groups.firstIndex(where: { $0.id == g.id }) else { return }
        groups[i] = g; log(.updated, "Bird Group", g.name); afterMutation()
    }
    func deleteGroup(_ g: BirdGroup) {
        groups.removeAll { $0.id == g.id }; log(.deleted, "Bird Group", g.name); afterMutation()
    }

    // MARK: - Coops CRUD

    func addCoop(_ c: Coop) { coops.insert(c, at: 0); log(.created, "Coop", c.name); afterMutation() }
    func updateCoop(_ c: Coop) {
        guard let i = coops.firstIndex(where: { $0.id == c.id }) else { return }
        coops[i] = c; log(.updated, "Coop", c.name); afterMutation()
    }
    func deleteCoop(_ c: Coop) { coops.removeAll { $0.id == c.id }; log(.deleted, "Coop", c.name); afterMutation() }

    // MARK: - Ingredients CRUD

    func addIngredient(_ i: Ingredient) { ingredients.insert(i, at: 0); log(.created, "Ingredient", i.name); afterMutation() }
    func updateIngredient(_ i: Ingredient) {
        guard let idx = ingredients.firstIndex(where: { $0.id == i.id }) else { return }
        ingredients[idx] = i; log(.updated, "Ingredient", i.name); afterMutation()
    }
    func deleteIngredient(_ i: Ingredient) { ingredients.removeAll { $0.id == i.id }; log(.deleted, "Ingredient", i.name); afterMutation() }

    func restock(_ ingredient: Ingredient, addKg: Double) {
        guard let idx = ingredients.firstIndex(where: { $0.id == ingredient.id }) else { return }
        ingredients[idx].stockKg += addKg
        log(.updated, "Stock", "\(ingredient.name) +\(String(format: "%.1f", addKg)) kg")
        afterMutation()
    }

    // MARK: - Recipes

    func addRecipe(_ r: Recipe) { recipes.insert(r, at: 0); log(.created, "Recipe", r.name); afterMutation() }
    func deleteRecipe(_ r: Recipe) { recipes.removeAll { $0.id == r.id }; log(.deleted, "Recipe", r.name); afterMutation() }

    /// Deduct the recipe's ingredient weights from stock (one mixed batch).
    func mixBatch(_ r: Recipe) {
        for comp in r.components {
            if let idx = ingredients.firstIndex(where: { $0.id == comp.ingredientId }) {
                ingredients[idx].stockKg = max(0, ingredients[idx].stockKg - comp.grams / 1000)
            }
        }
        log(.completed, "Mix", "Mixed batch: \(r.name)")
        afterMutation()
    }

    // MARK: - Records

    func addRecord(_ r: CareRecord) { records.insert(r, at: 0); log(.created, "Record", r.category.title); afterMutation() }
    func deleteRecord(_ r: CareRecord) { records.removeAll { $0.id == r.id }; log(.deleted, "Record", r.category.title); afterMutation() }

    // MARK: - Tasks

    func addTask(_ t: CareTask) { tasks.insert(t, at: 0); log(.created, "Task", t.title); afterMutation() }
    func toggleTask(_ t: CareTask) {
        guard let i = tasks.firstIndex(where: { $0.id == t.id }) else { return }
        tasks[i].isDone.toggle()
        log(tasks[i].isDone ? .completed : .updated, "Task", tasks[i].title)
        afterMutation()
    }
    func deleteTask(_ t: CareTask) { tasks.removeAll { $0.id == t.id }; log(.deleted, "Task", t.title); afterMutation() }

    func addRecommendationToTasks(_ r: Recommendation) {
        addTask(CareTask(title: r.title, detail: r.detail, dueDate: Date().addingTimeInterval(86400),
                         isDone: false, groupId: nil))
    }

    // MARK: - Events

    func addEvent(_ e: CalendarEvent) { events.insert(e, at: 0); log(.created, "Event", e.title); afterMutation() }
    func deleteEvent(_ e: CalendarEvent) { events.removeAll { $0.id == e.id }; log(.deleted, "Event", e.title); afterMutation() }

    // MARK: - Alerts

    func resolveAlert(_ a: AlertItem) {
        guard let i = alerts.firstIndex(where: { $0.id == a.id }) else { return }
        alerts[i].isResolved = true; log(.completed, "Alert", a.title); afterMutation(refreshAlertsToo: false)
    }
    func snoozeAlert(_ a: AlertItem, hours: Int = 24) {
        guard let i = alerts.firstIndex(where: { $0.id == a.id }) else { return }
        alerts[i].snoozedUntil = Date().addingTimeInterval(TimeInterval(hours * 3600))
        log(.updated, "Alert", "Snoozed: \(a.title)"); afterMutation(refreshAlertsToo: false)
    }

    var activeAlerts: [AlertItem] { alerts.filter { $0.isActive }.sorted { $0.createdAt > $1.createdAt } }

    func refreshAlerts() {
        var desired: [AlertItem] = []
        // Low stock
        for ing in ingredients where ing.stockKg < 3 {
            desired.append(AlertItem(title: "Low stock: \(ing.name)",
                                     message: "Only \(String(format: "%.1f", ing.stockKg)) kg left. Restock soon.",
                                     severity: ing.stockKg < 1 ? .critical : .warning))
        }
        // Group risk
        for g in groups where g.status == .risk {
            desired.append(AlertItem(title: "Health risk: \(g.name)",
                                     message: "Group flagged as risk. A check is required.",
                                     severity: .critical))
        }
        for g in groups where g.status == .watch {
            desired.append(AlertItem(title: "Watch: \(g.name)",
                                     message: "Keep an eye on this group.", severity: .warning))
        }
        // Overdue tasks
        let overdue = tasks.filter { !$0.isDone && ($0.dueDate ?? .distantFuture) < Date() }
        if !overdue.isEmpty {
            desired.append(AlertItem(title: "Tasks missed",
                                     message: "\(overdue.count) task(s) are overdue.", severity: .warning))
        }
        // Merge: add ones not already present (by title) among non-resolved
        let existingTitles = Set(alerts.filter { !$0.isResolved }.map { $0.title })
        for d in desired where !existingTitles.contains(d.title) {
            alerts.insert(d, at: 0)
        }
    }

    // MARK: - Recommendations (derived)

    func refreshRecommendations() {
        var recs: [Recommendation] = recommendations.filter { $0.isSaved }
        func add(_ title: String, _ detail: String, _ icon: String) {
            if !recs.contains(where: { $0.title == title }) {
                recs.append(Recommendation(title: title, detail: detail, icon: icon))
            }
        }
        if ingredients.contains(where: { $0.stockKg < 3 }) {
            add("Restock low ingredients", "Some ingredients are running low and may interrupt your mixes.", "tray.and.arrow.down.fill")
        }
        if groups.contains(where: { $0.status != .healthy }) {
            add("Inspect flagged groups", "Check water, feed and signs of illness in flagged groups.", "stethoscope")
        }
        if recipes.isEmpty {
            add("Create your first recipe", "Use the calculator to build a balanced mix for your flock.", "wand.and.stars")
        }
        let layingNoCalcium = groups.contains { $0.birdType == .chicken }
        if layingNoCalcium {
            add("Add calcium for layers", "Laying hens need extra calcium — add shell grit to the mix.", "circle.hexagongrid.fill")
        }
        add("Track daily water", "Log water intake daily to spot health issues early.", "drop.fill")
        recommendations = recs
    }

    func saveRecommendation(_ r: Recommendation) {
        guard let i = recommendations.firstIndex(where: { $0.id == r.id }) else { return }
        recommendations[i].isSaved.toggle(); afterMutation(refreshRecsToo: false)
    }

    // MARK: - Notes

    func addNote(_ n: Note) { notes.insert(n, at: 0); log(.created, "Note", n.title); afterMutation() }
    func deleteNote(_ n: Note) { notes.removeAll { $0.id == n.id }; log(.deleted, "Note", n.title); afterMutation() }

    // MARK: - Expenses

    func addExpense(_ e: Expense) { expenses.insert(e, at: 0); log(.created, "Expense", e.title); afterMutation() }
    func deleteExpense(_ e: Expense) { expenses.removeAll { $0.id == e.id }; log(.deleted, "Expense", e.title); afterMutation() }

    var totalExpenses: Double { expenses.reduce(0) { $0 + $1.amount } }
    func expenses(in category: ExpenseCategory) -> Double {
        expenses.filter { $0.category == category }.reduce(0) { $0 + $1.amount }
    }

    // MARK: - Derived dashboard metrics

    var totalBirds: Int { groups.reduce(0) { $0 + $1.count } }
    var todayTasks: [CareTask] {
        tasks.filter { t in
            guard let due = t.dueDate else { return !t.isDone }
            return Calendar.current.isDateInToday(due) || (!t.isDone && due < Date())
        }
    }
    var healthyShare: Double {
        guard !groups.isEmpty else { return 0 }
        return Double(groups.filter { $0.status == .healthy }.count) / Double(groups.count)
    }

    // MARK: - Feed mix calculation (core feature)

    func mixResult(components: [RecipeComponent], birdType: BirdType, goal: FeedGoal, stage: AgeStage) -> MixResult {
        var result = MixResult()
        let total = components.reduce(0) { $0 + $1.grams }
        guard total > 0 else { return result }
        result.totalWeightG = total

        var proteinG = 0.0, fatG = 0.0, fiberG = 0.0, calciumG = 0.0
        var energyKcal = 0.0, vitaminWeighted = 0.0, cost = 0.0
        var comp: [(String, Double, Color)] = []

        for c in components {
            guard let ing = ingredient(c.ingredientId) else { continue }
            let portion = c.grams / 100.0          // multiples of 100 g
            proteinG += portion * ing.protein
            fatG += portion * ing.fat
            fiberG += portion * ing.fiber
            calciumG += portion * ing.calcium
            energyKcal += portion * ing.energy
            vitaminWeighted += ing.vitaminIndex * c.grams
            cost += (c.grams / 1000.0) * ing.costPerKg
            comp.append((ing.name, c.grams / total * 100, ing.category.color))
        }

        result.proteinPct = proteinG / total * 100
        result.fatPct = fatG / total * 100
        result.fiberPct = fiberG / total * 100
        result.calciumPct = calciumG / total * 100
        result.energyPerKg = energyKcal / total * 1000
        result.vitaminIndex = vitaminWeighted / total
        result.totalCost = cost
        result.costPerKg = cost / (total / 1000.0)
        result.composition = comp.sorted { $0.1 > $1.1 }

        // Balance score vs. targets
        let t = NutrientTargets.target(birdType: birdType, goal: goal, stage: stage)
        func penalty(_ value: Double, _ target: Double, weight: Double) -> Double {
            guard target > 0 else { return 0 }
            return abs(value - target) / target * weight
        }
        var score = 100.0
        score -= penalty(result.proteinPct, t.protein, weight: 70)
        score -= penalty(result.energyPerKg, t.energy, weight: 30)
        score -= penalty(result.calciumPct, t.calcium, weight: 20)
        if result.vitaminIndex < 35 { score -= 10 }
        result.balanceScore = max(0, min(100, Int(score)))
        return result
    }

    // MARK: - Mutation hook

    private func afterMutation(refreshAlertsToo: Bool = true, refreshRecsToo: Bool = true) {
        if refreshAlertsToo { refreshAlerts() }
        if refreshRecsToo { refreshRecommendations() }
        objectWillChange.send()
    }

    // MARK: - Seed data

    private func seed() {
        ingredients = DataStore.seedIngredients()

        let coopA = Coop(name: "North Coop", capacity: 40, occupied: 24, condition: .good, notes: "Recently cleaned.")
        let coopB = Coop(name: "Duck Pond House", capacity: 25, occupied: 12, condition: .fair, notes: "Needs new bedding.")
        coops = [coopA, coopB]

        groups = [
            BirdGroup(name: "Layer Flock A", birdType: .chicken, count: 24, ageWeeks: 32,
                      coop: "North Coop", notes: "Good production.", status: .healthy),
            BirdGroup(name: "Broiler Batch", birdType: .chicken, count: 18, ageWeeks: 5,
                      coop: "North Coop", notes: "Fast growers.", status: .watch),
            BirdGroup(name: "Backyard Ducks", birdType: .duck, count: 12, ageWeeks: 14,
                      coop: "Duck Pond House", notes: "", status: .healthy)
        ]

        let now = Date()
        tasks = [
            CareTask(title: "Clean coop", detail: "North Coop deep clean", dueDate: now, isDone: false),
            CareTask(title: "Check water", detail: "All groups", dueDate: now, isDone: false),
            CareTask(title: "Prepare feed", detail: "Layer mix batch", dueDate: now.addingTimeInterval(3600), isDone: false)
        ]

        records = (0..<7).map { i in
            CareRecord(groupId: groups.first?.id, date: now.addingTimeInterval(Double(-i) * 86400),
                       value: Double(18 + Int.random(in: -4...4)), category: .eggs, notes: "")
        }

        events = [
            CalendarEvent(title: "Vaccination", date: now.addingTimeInterval(2 * 86400), category: .treatment, notes: ""),
            CalendarEvent(title: "Feed delivery", date: now.addingTimeInterval(86400), category: .feeding, notes: "")
        ]

        expenses = [
            Expense(title: "Corn 50kg", amount: 32, category: .feed, date: now.addingTimeInterval(-2 * 86400), notes: ""),
            Expense(title: "Vitamins", amount: 14, category: .medicine, date: now.addingTimeInterval(-5 * 86400), notes: "")
        ]

        log(.created, "App", "Welcome to SmartFeed")
        save()
    }

    static func seedIngredients() -> [Ingredient] {
        [
            Ingredient(name: "Corn (Maize)", category: .grain, protein: 8.5, fat: 3.8, fiber: 2.2, energy: 365, calcium: 0.02, vitaminIndex: 30, costPerKg: 0.45, stockKg: 28),
            Ingredient(name: "Wheat", category: .grain, protein: 12.5, fat: 1.9, fiber: 2.6, energy: 330, calcium: 0.05, vitaminIndex: 35, costPerKg: 0.40, stockKg: 16),
            Ingredient(name: "Soybean Meal", category: .protein, protein: 44.0, fat: 1.5, fiber: 7.0, energy: 320, calcium: 0.27, vitaminIndex: 45, costPerKg: 0.65, stockKg: 9),
            Ingredient(name: "Fish Meal", category: .protein, protein: 62.0, fat: 9.0, fiber: 1.0, energy: 300, calcium: 4.0, vitaminIndex: 70, costPerKg: 1.20, stockKg: 4),
            Ingredient(name: "Sunflower Meal", category: .protein, protein: 30.0, fat: 2.5, fiber: 21.0, energy: 250, calcium: 0.35, vitaminIndex: 40, costPerKg: 0.55, stockKg: 6),
            Ingredient(name: "Limestone (Shell Grit)", category: .mineral, protein: 0, fat: 0, fiber: 0, energy: 0, calcium: 38.0, vitaminIndex: 5, costPerKg: 0.15, stockKg: 2.5),
            Ingredient(name: "Alfalfa Greens", category: .greens, protein: 17.0, fat: 2.5, fiber: 25.0, energy: 200, calcium: 1.4, vitaminIndex: 85, costPerKg: 0.35, stockKg: 7),
            Ingredient(name: "Vitamin Premix", category: .supplement, protein: 0, fat: 0, fiber: 0, energy: 0, calcium: 0.5, vitaminIndex: 100, costPerKg: 3.50, stockKg: 1.2),
            Ingredient(name: "Barley", category: .grain, protein: 11.0, fat: 1.8, fiber: 5.0, energy: 300, calcium: 0.06, vitaminIndex: 32, costPerKg: 0.38, stockKg: 12)
        ]
    }
}

// MARK: - Formatting helpers

protocol Ding {
    func chime() async -> Bool
    func wireBell()
}

final class DeskDing: Ding {

    private let center = UNUserNotificationCenter.current()

    func chime() async -> Bool {
        let granted = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            center.requestAuthorization(options: [.alert, .badge, .sound]) { ok, _ in
                cont.resume(returning: ok)
            }
        }
        if granted { wireBell() }
        return granted
    }

    func wireBell() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}


enum Fmt {
    static func date(_ d: Date, style: DateFormatter.Style = .medium) -> String {
        let f = DateFormatter(); f.dateStyle = style; f.timeStyle = .none
        return f.string(from: d)
    }
    static func dateTime(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
        return f.string(from: d)
    }
    static func money(_ v: Double, symbol: String = AppPrefs.currencySymbol) -> String {
        String(format: "\(symbol)%.2f", v)
    }
    static func short(_ v: Double) -> String {
        v == v.rounded() ? String(format: "%.0f", v) : String(format: "%.1f", v)
    }
}
