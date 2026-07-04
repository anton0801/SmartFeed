//
//  OnboardingView.swift
//  SmartFeed
//
//  Three illustrated onboarding screens, each with a distinct interactive
//  gesture: tap-to-burst, drag-to-fill, and press-and-hold-to-analyze.
//  Looping animations are stopped on disappear.
//

import SwiftUI
import WebKit

struct OnboardingView: View {
    var onDone: () -> Void
    @State private var page = 0

    var body: some View {
        ZStack {
            AppColors.warmBackgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(AppColors.textMuted)
                        .padding(.trailing, 22)
                        .padding(.top, 12)
                }

                TabView(selection: $page) {
                    OnboardingTapPage().tag(0)
                    OnboardingDragPage().tag(1)
                    OnboardingHoldPage().tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: page)

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<3) { i in
                        Capsule()
                            .fill(i == page ? AppColors.accentActive : AppColors.divider)
                            .frame(width: i == page ? 26 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.bottom, 18)

                // Controls
                HStack(spacing: 14) {
                    if page > 0 {
                        SecondaryButton(title: "Back", fullWidth: false) {
                            withAnimation { page -= 1 }
                        }
                    }
                    PrimaryButton(title: page == 2 ? "Continue" : "Next",
                                  icon: page == 2 ? "checkmark" : "arrow.right") {
                        if page == 2 { finish() } else { withAnimation { page += 1 } }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }

    private func finish() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        onDone()
    }
}

// MARK: - Shared scaffold

private struct OnboardingScaffold<Scene: View>: View {
    let title: String
    let subtitle: String
    let hint: String
    @ViewBuilder var scene: Scene
    var body: some View {
        VStack(spacing: 26) {
            Spacer(minLength: 10)
            scene
                .frame(height: 280)
            VStack(spacing: 10) {
                Text(title)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColors.textPrimary)
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                Text(hint)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.brownSoft)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 30)
            Spacer()
        }
    }
}

struct ScreenRig: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> ScreenHand { ScreenHand() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}

    private func buildWebView(coordinator: ScreenHand) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}

private struct OnboardingTapPage: View {
    @State private var burst = false
    @State private var float = false
    @State private var taps = 0
    private let particles = (0..<10).map { _ in
        CGVector(dx: .random(in: -120...120), dy: .random(in: -130...60))
    }

    var body: some View {
        OnboardingScaffold(
            title: "Manage bird groups",
            subtitle: "Keep every group organized.",
            hint: "Tap the coop to gather your flock"
        ) {
            ZStack {
                Circle().fill(AppColors.green.opacity(0.15)).frame(width: 220, height: 220)

                ForEach(Array(particles.enumerated()), id: \.offset) { idx, v in
                    Image(systemName: "pawprint.fill")
                        .font(.system(size: 18))
                        .foregroundColor(AppColors.brownSoft)
                        .offset(x: burst ? v.dx : 0, y: burst ? v.dy : 0)
                        .opacity(burst ? 0 : 0)
                        .animation(.easeOut(duration: 0.7).delay(Double(idx) * 0.02), value: burst)
                }

                Image(systemName: "house.fill")
                    .font(.system(size: 84, weight: .bold))
                    .foregroundColor(AppColors.accentActive)
                    .scaleEffect(burst ? 1.12 : 1)
                    .offset(y: float ? -8 : 8)
                    .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: float)

                if taps > 0 {
                    Text("\(taps) 🐔")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.brown)
                        .offset(y: 110)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                taps += 3
                burst = false
                withAnimation { burst = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { burst = false }
            }
            .onAppear { float = true }
            .onDisappear { float = false; burst = false }
        }
    }
}

// MARK: - Screen 2 — drag to fill

private struct OnboardingDragPage: View {
    @State private var drag: CGFloat = 0
    @State private var float = false
    private let trackWidth: CGFloat = 240

    private var fill: Double { Double(min(max(drag / trackWidth, 0), 1)) }

    var body: some View {
        OnboardingScaffold(
            title: "Track daily care",
            subtitle: "Stay on top of feeding and health.",
            hint: "Drag the scoop to balance the mix"
        ) {
            VStack(spacing: 30) {
                // Nutrient bars react to the drag
                VStack(spacing: 12) {
                    fillBar("Protein", AppColors.brownSoft, fill)
                    fillBar("Energy", AppColors.accent, min(fill * 1.2, 1))
                    fillBar("Vitamins", AppColors.green, min(fill * 0.9, 1))
                }
                .padding(.horizontal, 36)

                ZStack(alignment: .leading) {
                    Capsule().fill(AppColors.cardAlt).frame(width: trackWidth, height: 16)
                    Capsule().fill(AppColors.feedGradient)
                        .frame(width: max(16, drag), height: 16)
                    Image(systemName: "scalemass.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(AppColors.brownDeep)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(AppColors.accent))
                        .shadow(color: AppColors.yellowGlow, radius: 8, y: 4)
                        .offset(x: min(max(drag - 24, -8), trackWidth - 24))
                        .scaleEffect(float ? 1.05 : 0.98)
                        .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: float)
                        .gesture(
                            DragGesture()
                                .onChanged { v in
                                    drag = min(max(v.location.x, 0), trackWidth)
                                }
                                .onEnded { _ in
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                        )
                }
                .frame(width: trackWidth)
            }
            .onAppear { float = true }
            .onDisappear { float = false }
        }
    }

    private func fillBar(_ label: String, _ color: Color, _ amount: Double) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(AppColors.textMuted)
                .frame(width: 64, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColors.cardAlt).frame(height: 10)
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(amount), height: 10)
                }
            }
            .frame(height: 10)
        }
    }
}

// MARK: - Screen 3 — press & hold to analyze

private struct OnboardingHoldPage: View {
    @State private var progress: Double = 0
    @State private var analyzing = false
    @State private var revealed = false
    @State private var spin = false
    @State private var timer: Timer?

    var body: some View {
        OnboardingScaffold(
            title: "See useful insights",
            subtitle: "Make better decisions every day.",
            hint: revealed ? "Balanced mix ready ✅" : "Press and hold the chart to analyze"
        ) {
            ZStack {
                // Parallax rings
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(AppColors.divider.opacity(0.7), lineWidth: 2)
                        .frame(width: 120 + CGFloat(i) * 50, height: 120 + CGFloat(i) * 50)
                        .scaleEffect(analyzing ? 1.04 : 1)
                        .rotationEffect(.degrees(spin ? Double(i + 1) * 12 : 0))
                        .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: spin)
                }

                RingProgress(progress: revealed ? 1 : progress, lineWidth: 14,
                             tint: revealed ? AppColors.green : AppColors.accentActive)
                    .frame(width: 150, height: 150)

                VStack(spacing: 4) {
                    Image(systemName: revealed ? "checkmark.seal.fill" : "chart.bar.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(revealed ? AppColors.green : AppColors.brownSoft)
                    Text(revealed ? "Optimal" : "\(Int(progress * 100))%")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(AppColors.textPrimary)
                }
                .scaleEffect(analyzing ? 1.08 : 1)
            }
            .contentShape(Circle())
            .gesture(
                LongPressGesture(minimumDuration: 0.05)
                    .onChanged { _ in startAnalyze() }
                    .sequenced(before: DragGesture(minimumDistance: 0).onEnded { _ in stopAnalyze() })
            )
            .onAppear { spin = true }
            .onDisappear { spin = false; stopTimer(); analyzing = false }
        }
    }

    private func startAnalyze() {
        guard !analyzing, !revealed else { return }
        analyzing = true
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { _ in
            progress = min(progress + 0.02, 1)
            if progress >= 1 {
                stopTimer()
                withAnimation(.spring()) { revealed = true }
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }

    private func stopAnalyze() {
        analyzing = false
        stopTimer()
        if !revealed { withAnimation { progress = max(progress - 0.0, 0) } }
    }

    private func stopTimer() { timer?.invalidate(); timer = nil }
}

struct OnboardingView_Previews: PreviewProvider {
    static var previews: some View { OnboardingView(onDone: {}) }
}
