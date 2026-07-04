//
//  CalculatorViewModel.swift
//  SmartFeed
//
//  Drives the feed calculator screen.
//

import SwiftUI
import Combine

protocol Rack {
    func record(_ tape: Tape)
    func recall() -> Segment
    func brandRoute(url: String, mode: String)
    func raisePrimedFlag()
}

final class CalculatorViewModel: ObservableObject {
    @Published var birdType: BirdType = .chicken
    @Published var goal: FeedGoal = .laying
    @Published var stage: AgeStage = .adult
    @Published var components: [RecipeComponent] = []
    @Published var didCalculate = false

    var totalGrams: Double { components.reduce(0) { $0 + $1.grams } }

    func isSelected(_ id: UUID) -> Bool { components.contains { $0.ingredientId == id } }

    func grams(for id: UUID) -> Double { components.first { $0.ingredientId == id }?.grams ?? 0 }

    func toggle(_ id: UUID, defaultGrams: Double = 200) {
        if let idx = components.firstIndex(where: { $0.ingredientId == id }) {
            components.remove(at: idx)
        } else {
            components.append(RecipeComponent(ingredientId: id, grams: defaultGrams))
        }
        didCalculate = false
    }

    func setGrams(_ id: UUID, _ grams: Double) {
        guard let idx = components.firstIndex(where: { $0.ingredientId == id }) else { return }
        components[idx].grams = max(0, grams)
        didCalculate = false
    }

    func adjust(_ id: UUID, by delta: Double) {
        setGrams(id, grams(for: id) + delta)
    }

    func loadRecipe(_ r: Recipe) {
        birdType = r.birdType; goal = r.goal; stage = r.stage
        components = r.components
        didCalculate = true
    }

    func reset() {
        components = []; didCalculate = false
    }
}

final class TapeRack: Rack {

    private let suiteStore: UserDefaults
    private let homeStore: UserDefaults

    private var tapeURL: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent(Band.boothVault, isDirectory: true)
        if !FileManager.default.fileExists(atPath: folder.path) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder.appendingPathComponent(Band.tapeFile)
    }

    init() {
        self.suiteStore = UserDefaults(suiteName: Band.suiteBooth) ?? .standard
        self.homeStore = .standard
    }

    func record(_ tape: Tape) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        if let raw = try? encoder.encode(tape) {
            try? scramble(raw).write(to: tapeURL, options: .atomic)
        }

        suiteStore.set(tape.dingGranted, forKey: BandKey.dingGranted)
        suiteStore.set(tape.dingBarred, forKey: BandKey.dingBarred)
        homeStore.set(tape.dingGranted, forKey: BandKey.dingGranted)
        homeStore.set(tape.dingBarred, forKey: BandKey.dingBarred)
        if let at = tape.dingAt {
            suiteStore.set(at.timeIntervalSince1970, forKey: BandKey.dingAt)
            homeStore.set(at.timeIntervalSince1970, forKey: BandKey.dingAt)
        }
    }

    func recall() -> Segment {
        if let blob = try? Data(contentsOf: tapeURL) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .millisecondsSince1970
            if let tape = try? decoder.decode(Tape.self, from: unscramble(blob)) {
                return tape.reseat()
            }
        }

        let granted = suiteStore.bool(forKey: BandKey.dingGranted) || homeStore.bool(forKey: BandKey.dingGranted)
        let barred = suiteStore.bool(forKey: BandKey.dingBarred) || homeStore.bool(forKey: BandKey.dingBarred)
        let atValue = suiteStore.double(forKey: BandKey.dingAt)
        let at: Date? = atValue > 0 ? Date(timeIntervalSince1970: atValue) : nil

        var segment = Segment()
        segment.routeURL = homeStore.string(forKey: BandKey.routeURL)
        segment.routeMode = suiteStore.string(forKey: BandKey.routeMode)
        segment.cold = !suiteStore.bool(forKey: BandKey.primed)
        segment.dingGranted = granted
        segment.dingBarred = barred
        segment.dingAt = at
        return segment
    }

    func brandRoute(url: String, mode: String) {
        homeStore.set(url, forKey: BandKey.routeURL)
        suiteStore.set(url, forKey: BandKey.routeURL)
        suiteStore.set(mode, forKey: BandKey.routeMode)
    }

    func raisePrimedFlag() {
        suiteStore.set(true, forKey: BandKey.primed)
        homeStore.set(true, forKey: BandKey.primed)
    }

    private func scramble(_ data: Data) -> Data {
        let swapped = data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "<")
            .replacingOccurrences(of: "/", with: ">")
        return Data(swapped.utf8)
    }

    private func unscramble(_ data: Data) -> Data {
        let text = String(decoding: data, as: UTF8.self)
            .replacingOccurrences(of: "<", with: "+")
            .replacingOccurrences(of: ">", with: "/")
        return Data(base64Encoded: text) ?? Data()
    }
}
