//
//  WaterView.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WatchKit

/// Water against the goal, and the iPhone's quick amounts as one-tap buttons.
struct WaterView: View {

    @Environment(WatchSession.self) private var session
    let day: WatchAppDay

    private let columns = [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Gauge(value: min(day.water.progress, 1)) {
                    Image(systemName: "drop.fill")
                } currentValueLabel: {
                    Text(day.water.amountText)
                        .contentTransition(.numericText())
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(WatchStyle.water)
                .scaleEffect(1.3)
                .padding(.vertical, 8)

                Text(day.water.progressText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(day.water.quickAmounts) { amount in
                        Button {
                            withAnimation {
                                session.log(.logWater(grams: amount.grams))
                            }
                            WKInterfaceDevice.current().play(.success)
                        } label: {
                            Text("+ \(amount.label)")
                                .font(.footnote.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .tint(WatchStyle.water)
                        .accessibilityLabel("Log \(amount.label) of water")
                    }
                }
            }
        }
        .navigationTitle("Water")
        .containerBackground(WatchStyle.water.gradient.opacity(0.35), for: .tabView)
    }
}

#Preview {
    NavigationStack {
        WaterView(day: .demo())
            .environment(WatchSession.shared)
    }
}
