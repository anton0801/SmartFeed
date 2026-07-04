import SwiftUI
import Combine
import Network

private struct Seed: Identifiable {
    let id = UUID()
    let x: CGFloat        // 0...1 horizontal position
    let size: CGFloat
    let delay: Double
    let duration: Double
    let symbol: String
}

struct LaunchView: View {

    @State private var isVisible = true
    @State private var networkMonitor = NWPathMonitor()
    @State private var bgShift = false          // layer 1: background gradient
    @State private var seedsFalling = false     // layer 2: midground seeds
    @State private var cancellables = Set<AnyCancellable>()
    @State private var logoIn = false           // layer 3: logo entrance
    @State private var titleIn = false
    @State private var ringPulse = false
    @StateObject private var console = Console()
    @State private var exiting = false

    private let seeds: [Seed] = (0..<14).map { i in
        let symbols = ["leaf.fill", "circle.fill", "drop.fill"]
        return Seed(x: CGFloat.random(in: 0.05...0.95),
                    size: CGFloat.random(in: 8...18),
                    delay: Double(i) * 0.18,
                    duration: Double.random(in: 2.2...3.6),
                    symbol: symbols[i % symbols.count])
    }

    var body: some View {
        NavigationView {
            GeometryReader { geo in
                ZStack {
                    // ---- Layer 1: shifting warm background ----
                    LinearGradient(
                        colors: [Color(hex: "#FFFBEB"), Color(hex: "#FDE68A"), Color(hex: "#FACC15")],
                        startPoint: bgShift ? .topLeading : .bottomLeading,
                        endPoint: bgShift ? .bottomTrailing : .topTrailing
                    )
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 3).repeatForever(autoreverses: true), value: bgShift)
                    
                    Image("feed_board_loadings")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .ignoresSafeArea()
                        .opacity(0.35)
                        .blur(radius: 5.5)

                    // Soft glow blobs
                    Circle().fill(AppColors.green.opacity(0.18))
                        .frame(width: 260, height: 260)
                        .blur(radius: 60)
                        .offset(x: bgShift ? -90 : -120, y: bgShift ? -160 : -200)
                        .animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: bgShift)
                    
                    NavigationLink(
                        destination: ScreenView().navigationBarHidden(true),
                        isActive: $console.navigateToWeb
                    ) { EmptyView() }

                    // ---- Layer 2: falling grain seeds ----
                    ForEach(seeds) { seed in
                        Image(systemName: seed.symbol)
                            .font(.system(size: seed.size))
                            .foregroundColor(AppColors.brownSoft.opacity(0.55))
                            .position(x: geo.size.width * seed.x,
                                      y: seedsFalling ? geo.size.height * 0.62 : -40)
                            .opacity(seedsFalling ? 0.0 : 0.9)
                            .rotationEffect(.degrees(seedsFalling ? 220 : 0))
                            .animation(
                                .easeIn(duration: seed.duration)
                                    .repeatForever(autoreverses: false)
                                    .delay(seed.delay),
                                value: seedsFalling
                            )
                    }

                    NavigationLink(
                        destination: RootView().navigationBarBackButtonHidden(true),
                        isActive: $console.navigateToMain
                    ) { EmptyView() }
                    
                    // ---- Layer 3: logo + title ----
                    VStack(spacing: 22) {
                        ZStack {
                            Circle()
                                .stroke(AppColors.brown.opacity(0.25), lineWidth: 3)
                                .frame(width: 150, height: 150)
                                .scaleEffect(ringPulse ? 1.12 : 0.92)
                                .opacity(ringPulse ? 0 : 0.8)
                                .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false), value: ringPulse)

                            Circle()
                                .fill(AppColors.feedGradient)
                                .frame(width: 128, height: 128)
                                .shadow(color: AppColors.yellowGlow, radius: 24, x: 0, y: 10)

                            Image(systemName: "scalemass.fill")
                                .font(.system(size: 56, weight: .bold))
                                .foregroundColor(AppColors.brownDeep)
                                .scaleEffect(logoIn ? 1 : 0.4)
                                .rotationEffect(.degrees(logoIn ? 0 : -25))
                        }
                        .scaleEffect(logoIn ? (exiting ? 1.7 : 1) : 0.5)
                        .opacity(logoIn ? (exiting ? 0 : 1) : 0)

                        VStack(spacing: 8) {
                            Text("Smart Feed: Master")
                                .font(.system(size: 40, weight: .heavy, design: .rounded))
                                .foregroundColor(AppColors.brownDeep)
                            Text("Loading application...")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(AppColors.brown)
                        }
                        .opacity(titleIn ? (exiting ? 0 : 1) : 0)
                        .offset(y: titleIn ? 0 : 18)
                    }
                }
            }
            .ignoresSafeArea()
            .onAppear(perform: runSequence)
            .fullScreenCover(isPresented: $console.showPermissionPrompt) {
                ConsentAir(console: console)
            }
            .onDisappear {
                // Stop every infinite loop and reset to initial values.
                isVisible = false
                bgShift = false
                seedsFalling = false
                ringPulse = false
                logoIn = false
                titleIn = false
            }
            .fullScreenCover(isPresented: $console.showOfflineView) {
                OfflineCard()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // Staged sequence — a single coordinator using withAnimation + one exit hop.
    private func runSequence() {
        console.ignite()
       
        isVisible = true
        // Phase 1 (0–0.6s): background builds + loops begin
        withAnimation(.easeOut(duration: 0.6)) { bgShift = true }
        ringPulse = true
        wireNetworkMonitoring()
        // Phase 2 (0.6–1.4s): seeds start falling
        withAnimation(.linear.delay(0.5)) { seedsFalling = true }
        // Phase 3 (1.4–2.2s): logo + title spring entrance
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.9)) { logoIn = true }
        wireStreams()
        withAnimation(.spring(response: 0.55, dampingFraction: 0.7).delay(1.35)) { titleIn = true }

    }
    
    private func wireStreams() {
        NotificationCenter.default.publisher(for: .copyIn)
            .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
            .sink { data in
                console.ingestCopy(data)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .wiresIn)
            .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
            .sink { data in
                console.ingestWires(data)
            }
            .store(in: &cancellables)
    }
    
    private func wireNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            Task { @MainActor in
                console.networkConnectivityChanged(path.status == .satisfied)
            }
        }
        networkMonitor.start(queue: .global(qos: .background))
    }
    
}

struct ConsentAir: View {
    let console: Console

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()

                Image("feed_board")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea().opacity(0.9)

                if geometry.size.width < geometry.size.height {
                    VStack(spacing: 12) {
                        Spacer()
                        titleText
                            .multilineTextAlignment(.center)
                        subtitleText
                            .multilineTextAlignment(.center)
                        actionButtons
                    }
                    .padding(.bottom, 24)
                } else {
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 12) {
                            Spacer()
                            titleText
                            subtitleText
                        }
                        Spacer()
                        VStack {
                            Spacer()
                            actionButtons
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }

    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT\nBONUSES AND PROMOS")
            .font(.system(size: 24, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }

    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM\nOUR CASINO")
            .font(.system(size: 15, weight: .heavy, design: .rounded))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                console.acceptConsent()
            } label: {
                Image("feed_board_btn1")
                    .resizable()
                    .frame(width: 300, height: 55)
            }

            Button {
                console.skipConsent()
            } label: {
                Image("feed_board_btn2")
                    .resizable()
                    .frame(width: 276, height: 38)
            }
        }
        .padding(.horizontal, 12)
    }
}

struct OfflineCard: View {
    
    private var opac: Double = 0.65
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("feed_error")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .opacity(opac)
                    .blur(radius: 5.5)
                
                Image("feed_error_image")
                    .resizable()
                    .frame(width: 250, height: 250)
            }
        }
        .ignoresSafeArea()
    }
    
}
