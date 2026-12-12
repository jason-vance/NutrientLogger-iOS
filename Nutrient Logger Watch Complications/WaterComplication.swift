//
//  WaterComplication.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// Water against the goal, in the user's unit.
struct WaterComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Water", provider: DayProvider()) { entry in
            WaterComplicationView(day: entry.day)
        }
        .configurationDisplayName("Water")
        .description("Today's water against your goal.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct WaterComplicationView: View {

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
        .complicationBackground(WatchStyle.water)
    }

    private var progress: Double { min(day?.water.progress ?? 0, 1) }
    private var amount: String { day.map { ComplicationText.waterAmount($0.water.grams, unit: $0.water.unit) } ?? "–" }
    private var progressText: String { day?.water.progressText ?? "Open on iPhone" }

    private var circular: some View {
        Gauge(value: progress) {
            Image(systemName: "drop.fill")
        } currentValueLabel: {
            Text(amount)
                .minimumScaleFactor(0.5)
        }
        .gaugeStyle(.accessoryCircular)
        .tint(WatchStyle.water)
        .accessibilityLabel("Water: \(progressText)")
    }

    /// The amount in the corner, and the curved bar toward the goal, with no end labels (they
    /// hold about three characters).
    private var corner: some View {
        Text(amount)
            .font(.title3.weight(.semibold))
            .minimumScaleFactor(0.6)
            .widgetCurvesContent()
            .widgetLabel {
                Gauge(value: progress) {
                    Text("Water")
                }
                .tint(WatchStyle.water)
            }
            .accessibilityLabel("Water: \(progressText)")
    }

    private var inline: some View {
        Label(day.map { ComplicationText.water($0.water) } ?? "Open on iPhone", systemImage: "drop.fill")
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 3) {
            Label("Water", systemImage: "drop.fill")
                .font(.headline)
                .foregroundStyle(WatchStyle.water)
                .widgetAccentable()
            Text(progressText)
                .font(.footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            ProgressView(value: progress)
                .tint(WatchStyle.water)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(as: .accessoryRectangular) {
    WaterComplication()
} timeline: {
    DayEntry(date: .now, day: .demo())
}
