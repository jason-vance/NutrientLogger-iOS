//
//  LowestNutrientComplication.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// The vitamin or mineral the user is lowest on today (rectangular, which the Smart Stack shows,
/// and inline).
struct LowestNutrientComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LowestNutrient", provider: DayProvider()) { entry in
            LowestNutrientComplicationView(day: entry.day)
        }
        .configurationDisplayName("Lowest Today")
        .description("The vitamin or mineral you're lowest on today.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct LowestNutrientComplicationView: View {

    let day: WatchAppDay?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryInline {
                inline
            } else {
                rectangular
            }
        }
        .complicationBackground(WatchStyle.progressColor(gap?.progress))
    }

    private var gap: WatchAppDay.Nutrient? { day?.gaps.first }

    /// No gap: nothing logged yet, or every nutrient on target.
    private var noGapText: String {
        guard let day else { return "Open on iPhone" }
        return day.gapIds.isEmpty && day.calories.amount == 0 ? "Nothing logged" : "All on target"
    }

    @ViewBuilder private var inline: some View {
        // "Lowest: Pantothenic Acid 45%" ran past a round face's inline space.
        if let gap {
            Label(ComplicationText.nutrient(gap), systemImage: "arrow.down")
        } else {
            Text(noGapText)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Lowest today")
                .font(.caption2)
                .foregroundStyle(.secondary)
            if let gap {
                HStack {
                    Text(gap.name)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    Text(gap.percentText)
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(WatchStyle.progressColor(gap.progress))
                        .widgetAccentable()
                }
                ProgressView(value: min(gap.progress ?? 0, 1))
                    .tint(WatchStyle.progressColor(gap.progress))
                Text(gap.amountText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text(noGapText)
                    .font(.headline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(as: .accessoryRectangular) {
    LowestNutrientComplication()
} timeline: {
    DayEntry(date: .now, day: .demo())
}
