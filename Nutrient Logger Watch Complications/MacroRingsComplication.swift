//
//  MacroRingsComplication.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// Carbs, fat and protein as concentric rings, each filling toward its goal (circular, corner).
/// The corner adds a curved "C 160 · F 52 · P 88 g".
struct MacroRingsComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MacroRings", provider: DayProvider()) { entry in
            MacroRingsComplicationView(day: entry.day)
        }
        .configurationDisplayName("Macro Rings")
        .description("Carbs, fat and protein, each a ring filling toward its goal.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner])
    }
}

struct MacroRingsComplicationView: View {

    let day: WatchAppDay?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryCorner {
                rings(lineWidth: 3, spacing: 1)
                    .padding(2)
                    .widgetLabel {
                        Text(label)
                    }
            } else {
                rings(lineWidth: 5, spacing: 1.5)
            }
        }
        .complicationBackground(WatchStyle.protein)
    }

    private func rings(lineWidth: CGFloat, spacing: CGFloat) -> some View {
        MacroRingsView(
            carbs: day?.carbs.progress ?? 0,
            fat: day?.fat.progress ?? 0,
            protein: day?.protein.progress ?? 0,
            lineWidth: lineWidth,
            spacing: spacing
        )
    }

    /// "C 160 · F 52 · P 88 g"
    private var label: String {
        guard let day else { return "Open on iPhone" }
        return "C \(WatchStyle.whole(day.carbs.amount)) · F \(WatchStyle.whole(day.fat.amount)) · P \(WatchStyle.whole(day.protein.amount)) g"
    }
}

#Preview(as: .accessoryCircular) {
    MacroRingsComplication()
} timeline: {
    DayEntry(date: .now, day: .demo())
}

#Preview(as: .accessoryCorner) {
    MacroRingsComplication()
} timeline: {
    DayEntry(date: .now, day: .demo())
}
