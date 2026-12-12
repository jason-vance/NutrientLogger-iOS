//
//  CaloriesComplication.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// Calories against the goal: a ring (circular, corner), a line (inline), or with carbs, fat and
/// protein against their goals (rectangular, which the Smart Stack shows too).
struct CaloriesComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Calories", provider: DayProvider()) { entry in
            CaloriesComplicationView(day: entry.day)
        }
        .configurationDisplayName("Calories")
        .description("Today's calories against your goal, with carbs, fat and protein.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct CaloriesComplicationView: View {

    let day: WatchAppDay?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .accessoryCorner: corner
            case .accessoryRectangular: rectangular
            case .accessoryInline: inline
            default: circular
            }
        }
        .complicationBackground(WatchStyle.calories)
    }

    private var amount: String { day.map { WatchStyle.whole($0.calories.amount) } ?? "–" }
    private var goal: String { day.map { WatchStyle.whole($0.calories.goal) } ?? "–" }
    private var progress: Double { min(day?.calories.progress ?? 0, 1) }

    private var circular: some View {
        Gauge(value: progress) {
            Image(systemName: "flame.fill")
        } currentValueLabel: {
            Text(amount)
                .minimumScaleFactor(0.6)
        }
        .gaugeStyle(.accessoryCircular)
        .tint(WatchStyle.calories)
        .accessibilityLabel("\(amount) of \(goal) calories")
    }

    private var corner: some View {
        Image(systemName: "flame.fill")
            .font(.title3)
            .foregroundStyle(WatchStyle.calories)
            .widgetAccentable()
            .widgetLabel {
                Gauge(value: progress) {
                    Text("kcal")
                } currentValueLabel: {
                    Text(amount)
                } minimumValueLabel: {
                    Text(amount)
                } maximumValueLabel: {
                    Text(goal)
                }
                .tint(WatchStyle.calories)
            }
            .accessibilityLabel("\(amount) of \(goal) calories")
    }

    private var inline: some View {
        Label("\(amount) of \(goal) kcal", systemImage: "flame.fill")
    }

    @ViewBuilder private var rectangular: some View {
        if let day {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(WatchStyle.calories)
                    Text("\(amount) of \(goal) kcal")
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .widgetAccentable()
                MacroBar(letter: "C", goal: day.carbs, color: WatchStyle.carbs)
                MacroBar(letter: "F", goal: day.fat, color: WatchStyle.fat)
                MacroBar(letter: "P", goal: day.protein, color: WatchStyle.protein)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading) {
                Label("Calories", systemImage: "flame.fill")
                    .font(.headline)
                NoDayText()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// "C ▬▬▬▭ 160/250 g"
private struct MacroBar: View {
    let letter: String
    let goal: WatchAppDay.Goal
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Text(letter)
                .font(.caption2.weight(.bold))
                .foregroundStyle(color)
                .frame(width: 10, alignment: .leading)
            ProgressView(value: min(goal.progress, 1))
                .tint(color)
            Text("\(WatchStyle.whole(goal.amount))/\(WatchStyle.whole(goal.goal)) g")
                .font(.caption2)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

#Preview(as: .accessoryRectangular) {
    CaloriesComplication()
} timeline: {
    DayEntry(date: .now, day: .demo())
}

#Preview(as: .accessoryCircular) {
    CaloriesComplication()
} timeline: {
    DayEntry(date: .now, day: .demo())
}
