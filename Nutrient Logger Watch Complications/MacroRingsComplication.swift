//
//  MacroRingsComplication.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// Carbs, fat and protein as concentric rings, each filling toward its goal (circular, corner).
/// The corner adds the grams as a curved "C160 F52 P88", each in its ring's color.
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
                        label
                    }
                    .accessibilityLabel(accessibilityText)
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

    /// "C160 F52 P88": carbs, fat and protein in grams, colored like their rings, with the letters
    /// so a tinted face (one color) still says which is which. The corner's curved label holds
    /// only ten to twelve characters, so no spaces after the letters and no unit
    /// ("C 160 · F 52 · P 88 g" was cut).
    private var label: Text {
        guard let day else { return Text("Open iPhone") }
        let carbs = Text("C\(ComplicationText.number(day.carbs.amount))").foregroundStyle(WatchStyle.carbs)
        let fat = Text("F\(ComplicationText.number(day.fat.amount))").foregroundStyle(WatchStyle.fat)
        let protein = Text("P\(ComplicationText.number(day.protein.amount))").foregroundStyle(WatchStyle.protein)
        return Text("\(carbs) \(fat) \(protein)")
    }

    private var accessibilityText: String {
        guard let day else { return "Macros" }
        return "Carbs \(ComplicationText.number(day.carbs.amount)) grams, fat \(ComplicationText.number(day.fat.amount)) grams, protein \(ComplicationText.number(day.protein.amount)) grams"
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
