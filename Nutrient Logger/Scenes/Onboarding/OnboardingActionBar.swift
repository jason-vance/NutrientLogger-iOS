//
//  OnboardingActionBar.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI

extension View {

    /// Floats an onboarding step's main button over its scrolling content, the way the log form's
    /// button floats. Put it on the step's ScrollView: the content scrolls under the button and
    /// its end still scrolls up clear of it. Every step uses this, so the button keeps one shape
    /// and place through the whole flow.
    func onboardingActionBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                bar()
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 16)
        }
    }
}
