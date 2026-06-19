//
//  LaunchView.swift
//  SmartFeed
//
//  Thematic splash: drifting grain seeds fall into a feed bowl while the
//  logo and title spring in. Three simultaneously animated layers with a
//  staged sequence and a clean designed exit. All loops stop on disappear.
//

import SwiftUI

private struct Seed: Identifiable {
    let id = UUID()
    let x: CGFloat        // 0...1 horizontal position
    let size: CGFloat
    let delay: Double
    let duration: Double
    let symbol: String
}

struct LaunchView: View {
    var onFinish: () -> Void

    // Animation state flags (reset on disappear to stop loops).
    @State private var isVisible = true
    @State private var bgShift = false          // layer 1: background gradient
    @State private var seedsFalling = false     // layer 2: midground seeds
    @State private var logoIn = false           // layer 3: logo entrance
    @State private var titleIn = false
    @State private var ringPulse = false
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

                // Soft glow blobs
                Circle().fill(AppColors.green.opacity(0.18))
                    .frame(width: 260, height: 260)
                    .blur(radius: 60)
                    .offset(x: bgShift ? -90 : -120, y: bgShift ? -160 : -200)
                    .animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: bgShift)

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
                        Text("SmartFeed")
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(AppColors.brownDeep)
                        Text("Care for your birds smarter")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(AppColors.brown)
                    }
                    .opacity(titleIn ? (exiting ? 0 : 1) : 0)
                    .offset(y: titleIn ? 0 : 18)
                }
            }
        }
        .onAppear(perform: runSequence)
        .onDisappear {
            // Stop every infinite loop and reset to initial values.
            isVisible = false
            bgShift = false
            seedsFalling = false
            ringPulse = false
            logoIn = false
            titleIn = false
        }
    }

    // Staged sequence — a single coordinator using withAnimation + one exit hop.
    private func runSequence() {
        isVisible = true
        // Phase 1 (0–0.6s): background builds + loops begin
        withAnimation(.easeOut(duration: 0.6)) { bgShift = true }
        ringPulse = true
        // Phase 2 (0.6–1.4s): seeds start falling
        withAnimation(.linear.delay(0.5)) { seedsFalling = true }
        // Phase 3 (1.4–2.2s): logo + title spring entrance
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.9)) { logoIn = true }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.7).delay(1.35)) { titleIn = true }

        // Phase 4 (2.2–2.6s): hold, then designed exit (logo scales up + fades).
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                onFinish()
            }
        }
    }
}

struct LaunchView_Previews: PreviewProvider {
    static var previews: some View { LaunchView(onFinish: {}) }
}
