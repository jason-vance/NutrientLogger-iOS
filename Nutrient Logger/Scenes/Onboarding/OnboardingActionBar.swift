//
//  OnboardingActionBar.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI
import UIKit

extension View {

    /// Floats an onboarding step's main button over its scrolling content, the way the log form's
    /// button floats. Put it on the step's ScrollView: the content scrolls under the button and
    /// its end still scrolls up clear of it. Every step uses this, so the button keeps one shape
    /// and place through the whole flow.
    func onboardingActionBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        modifier(OnboardingActionBar(bar: bar()))
    }
}

/// The button steps aside while the keyboard is up: above the keyboard it covered the usual-day
/// search field and its results. Picking a result closes the keyboard and brings it back.
private struct OnboardingActionBar<Bar: View>: ViewModifier {

    let bar: Bar

    @State private var isKeyboardVisible = false

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !isKeyboardVisible {
                    VStack(spacing: 8) {
                        bar
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 16)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
    }
}
