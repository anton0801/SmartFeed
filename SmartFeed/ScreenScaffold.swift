//
//  ScreenScaffold.swift
//  SmartFeed
//
//  Shared screen chrome: warm background, large title and bottom inset that
//  clears the floating tab bar.
//

import SwiftUI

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
