//
//  UIComponents.swift
//  SmartFeed
//
//  Custom reusable component library: buttons, cards, fields, tiles, charts.
//

import SwiftUI

// MARK: - Card container

struct FarmCard<Content: View>: View {
    var padding: CGFloat = 16
    var background: Color = AppColors.card
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(AppColors.divider.opacity(0.6), lineWidth: 1)
            )
            .shadow(color: AppColors.softShadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Buttons

struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: {
            Haptics.impact(.medium)
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).fontWeight(.bold)
            }
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(AppColors.primaryButtonText)
            .padding(.vertical, 15)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, fullWidth ? 0 : 22)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppColors.feedGradient)
            )
            .shadow(color: AppColors.yellowGlow, radius: pressed ? 4 : 12, x: 0, y: 6)
            .scaleEffect(pressed ? 0.96 : 1)
        }
        .buttonStyle(.plain)
        .pressAction { pressed = $0 }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: pressed)
    }
}

struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: {
            Haptics.impact(.light)
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(AppColors.secondaryButtonText)
            .padding(.vertical, 15)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, fullWidth ? 0 : 22)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppColors.secondaryButtonBg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppColors.dividerStrong, lineWidth: 1.5)
            )
            .scaleEffect(pressed ? 0.96 : 1)
        }
        .buttonStyle(.plain)
        .pressAction { pressed = $0 }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: pressed)
    }
}

struct CircleIconButton: View {
    let icon: String
    var color: Color = AppColors.accent
    var fg: Color = AppColors.brown
    let action: () -> Void
    var body: some View {
        Button(action: {
            Haptics.impact(.light)
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(fg)
                .frame(width: 44, height: 44)
                .background(Circle().fill(color))
                .shadow(color: AppColors.softShadow, radius: 5, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Press gesture helper

struct PressActions: ViewModifier {
    var onPress: (Bool) -> Void
    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onPress(true) }
                .onEnded { _ in onPress(false) }
        )
    }
}
extension View {
    func pressAction(_ onPress: @escaping (Bool) -> Void) -> some View {
        modifier(PressActions(onPress: onPress))
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
            Spacer()
            if let actionTitle = actionTitle, let action = action {
                Button(actionTitle, action: action)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.brownSoft)
            }
        }
    }
}

// MARK: - Input fields

struct LabeledField: View {
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textMuted)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon).foregroundColor(AppColors.brownSoft)
                }
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .foregroundColor(AppColors.textPrimary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppColors.cardAlt)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            )
        }
    }
}

struct LabeledTextEditor: View {
    let label: String
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textMuted)
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .frame(minHeight: 90)
                    .padding(8)
                    .foregroundColor(AppColors.textPrimary)
                if text.isEmpty {
                    Text("Write a note…")
                        .foregroundColor(AppColors.textMuted.opacity(0.7))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppColors.cardAlt)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            )
        }
    }
}

// MARK: - Chips

struct SelectChip: View {
    let title: String
    let isSelected: Bool
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: {
            Haptics.impact(.light)
            action()
        }) {
            HStack(spacing: 6) {
                if let icon = icon { Image(systemName: icon).font(.system(size: 13, weight: .bold)) }
                Text(title).font(.system(size: 14, weight: .semibold, design: .rounded))
            }
            .foregroundColor(isSelected ? AppColors.primaryButtonText : AppColors.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                Capsule().fill(isSelected ? AppColors.accent : AppColors.cardAlt)
            )
            .overlay(
                Capsule().stroke(isSelected ? Color.clear : AppColors.divider, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let title: String
    let value: String
    let icon: String
    var tint: Color = AppColors.accent
    var body: some View {
        FarmCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    Circle().fill(tint.opacity(0.20)).frame(width: 40, height: 40)
                    Image(systemName: icon).foregroundColor(tint).font(.system(size: 17, weight: .bold))
                }
                Text(value)
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundColor(AppColors.textPrimary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.textMuted)
            }
        }
    }
}

// MARK: - Status pill

struct StatusPill: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(color.opacity(0.18)))
    }
}

// MARK: - Progress bar

struct NutrientBar: View {
    let label: String
    let value: Double          // current
    let target: Double         // ideal
    let unit: String
    var tint: Color = AppColors.accent

    private var ratio: Double {
        guard target > 0 else { return 0 }
        return min(value / target, 1.3)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(AppColors.textSecondary)
                Spacer()
                Text("\(value, specifier: "%.1f")\(unit) / \(target, specifier: "%.0f")\(unit)")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(AppColors.textMuted)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColors.cardAlt).frame(height: 10)
                    Capsule()
                        .fill(tint)
                        .frame(width: max(6, geo.size.width * CGFloat(min(ratio, 1.0))), height: 10)
                    if target > 0 {
                        Rectangle()
                            .fill(AppColors.brown.opacity(0.5))
                            .frame(width: 2, height: 16)
                            .offset(x: geo.size.width * 0.77)   // target reference mark
                    }
                }
            }
            .frame(height: 16)
        }
    }
}

// MARK: - Bar chart (custom, no external deps)

struct BarChartData: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    var color: Color = AppColors.chartActive
}

struct SimpleBarChart: View {
    let data: [BarChartData]
    var height: CGFloat = 160
    private var maxValue: Double { max(data.map { $0.value }.max() ?? 1, 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(data) { item in
                VStack(spacing: 6) {
                    Text(item.value >= 1 ? "\(Int(item.value))" : "")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.textMuted)
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(LinearGradient(colors: [item.color.opacity(0.7), item.color],
                                             startPoint: .bottom, endPoint: .top))
                        .frame(height: max(4, CGFloat(item.value / maxValue) * height))
                    Text(item.label)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(AppColors.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: height + 40)
    }
}

struct LineTrendChart: View {
    let values: [Double]
    var color: Color = AppColors.green
    var height: CGFloat = 140

    private var maxV: Double { max(values.max() ?? 1, 1) }
    private var minV: Double { values.min() ?? 0 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let range = max(maxV - minV, 1)
            let pts: [CGPoint] = values.enumerated().map { idx, v in
                let x = values.count <= 1 ? w / 2 : w * CGFloat(idx) / CGFloat(values.count - 1)
                let y = h - (CGFloat((v - minV) / range) * (h - 10)) - 5
                return CGPoint(x: x, y: y)
            }
            ZStack {
                if pts.count > 1 {
                    Path { p in
                        p.move(to: CGPoint(x: pts[0].x, y: h))
                        for pt in pts { p.addLine(to: pt) }
                        p.addLine(to: CGPoint(x: pts.last!.x, y: h))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [color.opacity(0.35), color.opacity(0.02)],
                                         startPoint: .top, endPoint: .bottom))
                    Path { p in
                        p.move(to: pts[0])
                        for pt in pts.dropFirst() { p.addLine(to: pt) }
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                }
                ForEach(Array(pts.enumerated()), id: \.offset) { _, pt in
                    Circle().fill(color).frame(width: 7, height: 7).position(pt)
                }
            }
        }
        .frame(height: height)
    }
}

struct RingProgress: View {
    let progress: Double      // 0...1
    var lineWidth: CGFloat = 12
    var tint: Color = AppColors.green
    var body: some View {
        ZStack {
            Circle().stroke(AppColors.cardAlt, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(AppColors.accent.opacity(0.18)).frame(width: 90, height: 90)
                Image(systemName: icon)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(AppColors.brownSoft)
            }
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
            Text(message)
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(AppColors.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
    }
}

// MARK: - Toast

struct ToastView: View {
    let message: String
    var icon: String = "checkmark.circle.fill"
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(.white)
            Text(message)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Capsule().fill(AppColors.greenActive))
        .shadow(color: AppColors.greenGlow, radius: 12, x: 0, y: 6)
    }
}

struct ToastModifier: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        ZStack {
            content
            if let message = message {
                VStack {
                    Spacer()
                    ToastView(message: message)
                        .padding(.bottom, 100)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation(.spring()) { self.message = nil }
                    }
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: message)
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View { modifier(ToastModifier(message: message)) }
    func screenBackground() -> some View {
        self.background(AppColors.warmBackgroundGradient.ignoresSafeArea())
    }
}
