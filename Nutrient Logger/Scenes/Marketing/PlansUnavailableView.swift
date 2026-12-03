//
//  PlansUnavailableView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/3/26.
//

import SwiftUI

/// Shown in place of the plan buttons when StoreKit returned none (offline, or the App Store
/// couldn't be reached). Without it the paywall just has no buttons and no explanation.
struct PlansUnavailableView: View {

    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text("Plans couldn't load")
                .font(.headline)
            Text("Make sure you're online, then try again.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Try Again", action: onRetry)
                .buttonStyle(.bordered)
                .padding(.top, 4)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    PlansUnavailableView(onRetry: {})
        .padding()
}
