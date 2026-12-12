//
//  TodayView.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI

/// Calories with the macro split, carbs/fat/protein against their goals, water, and the day's
/// biggest gap, which opens every vitamin and mineral.
struct TodayView: View {

    let day: WatchAppDay

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                MacrosPieChart(
                    calories: day.calories.amount,
                    calorieGoal: day.calories.goal,
                    carbs: day.carbs.amount,
                    fat: day.fat.amount,
                    protein: day.protein.amount,
                    config: .init(lineWidth: 9, margin: 3, totalLabelDisplay: .none, showFlameSymbol: true, caloriesFont: .title3)
                )
                .frame(width: 104, height: 104)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(WatchStyle.whole(day.calories.amount)) of \(WatchStyle.whole(day.calories.goal)) calories")

                Text("of \(WatchStyle.whole(day.calories.goal)) kcal")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                HStack(alignment: .top, spacing: 6) {
                    MacroColumn(name: "Carbs", goal: day.carbs, color: WatchStyle.carbs)
                    MacroColumn(name: "Fat", goal: day.fat, color: WatchStyle.fat)
                    MacroColumn(name: "Protein", goal: day.protein, color: WatchStyle.protein)
                }

                HStack {
                    Label(day.water.progressText, systemImage: "drop.fill")
                        .font(.footnote)
                        .labelStyle(TintedIconLabelStyle(tint: WatchStyle.water))
                    Spacer(minLength: 0)
                }

                NavigationLink {
                    NutrientListView(day: day)
                } label: {
                    LowestTodayLabel(day: day)
                }
            }
        }
        .navigationTitle("Today")
        .containerBackground(WatchStyle.calories.gradient.opacity(0.35), for: .tabView)
    }
}

private struct MacroColumn: View {
    let name: String
    let goal: WatchAppDay.Goal
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.caption2)
                .foregroundStyle(color)
            Text("\(WatchStyle.whole(goal.amount)) g")
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
            ProgressView(value: min(goal.progress, 1))
                .tint(color)
            Text("of \(WatchStyle.whole(goal.goal))")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name): \(WatchStyle.whole(goal.amount)) of \(WatchStyle.whole(goal.goal)) grams")
    }
}

private struct LowestTodayLabel: View {
    let day: WatchAppDay

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                if let gap = day.gaps.first {
                    Text("Lowest today")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("\(gap.name) \(gap.percentText)")
                        .font(.footnote.weight(.semibold))
                } else {
                    Text("Vitamins & Minerals")
                        .font(.footnote.weight(.semibold))
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

struct TintedIconLabelStyle: LabelStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.foregroundStyle(tint)
            configuration.title
        }
    }
}

#Preview {
    NavigationStack {
        TodayView(day: .demo())
    }
}
