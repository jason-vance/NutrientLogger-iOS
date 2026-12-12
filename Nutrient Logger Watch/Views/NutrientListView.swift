//
//  NutrientListView.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI

/// The Nutrition tab's vitamins and minerals, in its order, each against the user's target.
struct NutrientListView: View {

    let day: WatchAppDay

    var body: some View {
        List {
            if !day.gaps.isEmpty {
                Section("Lowest Today") {
                    ForEach(day.gaps) { NutrientRow(nutrient: $0) }
                }
            }
            if !day.vitamins.isEmpty {
                Section("Vitamins") {
                    ForEach(day.vitamins) { NutrientRow(nutrient: $0) }
                }
            }
            if !day.minerals.isEmpty {
                Section("Minerals") {
                    ForEach(day.minerals) { NutrientRow(nutrient: $0) }
                }
            }
        }
        .navigationTitle("Nutrients")
    }
}

private struct NutrientRow: View {
    let nutrient: WatchAppDay.Nutrient

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(nutrient.name)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(nutrient.percentText)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(WatchStyle.progressColor(nutrient.progress))
            }
            ProgressView(value: min(nutrient.progress ?? 0, 1))
                .tint(WatchStyle.progressColor(nutrient.progress))
            Text(nutrient.amountText)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        NutrientListView(day: .demo())
    }
}
