//
//  ScreenScaffold.swift
//  SmartFeed
//
//  Shared screen chrome: warm background, large title and bottom inset that
//  clears the floating tab bar.
//

import SwiftUI
import Foundation
import Combine

/// Vertical space so scroll content clears the floating custom tab bar.
struct TabBarSpacer: View {
    var body: some View { Color.clear.frame(height: 108) }
}

struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.textMuted)
                }
                content
                TabBarSpacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
        }
        .background(AppColors.warmBackgroundGradient.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.large)
    }
}

@MainActor
final class Console: ObservableObject {

    @Published var navigateToMain = false {
        didSet {
            if navigateToMain {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }

    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false

    private let studio: Studio
    private var cancellables = Set<AnyCancellable>()
    private var deadlineTask: Task<Void, Never>?
    private var uiLocked = false

    init() {
        self.studio = Station.shared.cast(Studio.self)
        wireSignals()
    }

    deinit {
        deadlineTask?.cancel()
    }
    
    func networkConnectivityChanged(_ connected: Bool) {
        if !connected {
            showOfflineView = true
        }
    }

    private func settle(_ signal: Signal) {
        guard !uiLocked else { return }

        switch signal {
        case .silence:
            break
        case .ding:
            showPermissionPrompt = true
        case .live:
            navigateToWeb = true
        case .dark:
            navigateToMain = true
        }
    }

    private func wireSignals() {
        studio.signalStream
            .receive(on: DispatchQueue.main)
            .sink { [weak self] signal in
                self?.settle(signal)
            }
            .store(in: &cancellables)
    }

    func ignite() {
        studio.ensureRacked()
        armDeadline()
    }

    func ingestCopy(_ data: [String: Any]) {
        Task {
            studio.takeCopy(data)
            await studio.broadcast()
        }
    }
    
    @Published var navigateToWeb = false {
        didSet {
            if navigateToWeb {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }


    func acceptConsent() {
        studio.acceptDing {
            self.showPermissionPrompt = false
        }
    }

    func skipConsent() {
        showPermissionPrompt = false
        studio.skipDing()
    }
    
    func ingestWires(_ data: [String: Any]) {
        studio.takeWires(data)
    }

    private func armDeadline() {
        deadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let self = self else { return }
            if self.studio.reportDark() {
                self.settle(.dark)
            }
        }
    }
}
