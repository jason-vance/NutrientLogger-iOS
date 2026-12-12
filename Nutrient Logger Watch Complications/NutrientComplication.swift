//
//  NutrientComplication.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import AppIntents
import SwiftUI
import WidgetKit

/// One vitamin or mineral against the user's target. Each face picks its own nutrient from the
/// complication list, which offers the diet's usual gaps first.
struct NutrientComplication: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Nutrient", intent: SelectNutrientIntent.self, provider: NutrientProvider()) { entry in
            NutrientComplicationView(nutrient: entry.nutrient)
        }
        .configurationDisplayName("Nutrient")
        .description("One vitamin or mineral against your target.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Choosing the nutrient

struct NutrientEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Nutrient"
    static let defaultQuery = NutrientEntityQuery()

    var id: String
    var name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    /// The nutrients the phone sent, the diet's gaps first; a sample list before it has sent any.
    static func choices() -> [NutrientEntity] {
        let day = WatchAppDayStore().load().display(on: .today) ?? .demo()
        return day.nutrientChoices.map { NutrientEntity(id: $0.id, name: $0.name) }
    }
}

struct NutrientEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [NutrientEntity] {
        NutrientEntity.choices().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [NutrientEntity] {
        NutrientEntity.choices()
    }

    func defaultResult() async -> NutrientEntity? {
        NutrientEntity.choices().first
    }
}

struct SelectNutrientIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Nutrient"
    static let description = IntentDescription("Choose the vitamin or mineral to show.")

    @Parameter(title: "Nutrient")
    var nutrient: NutrientEntity?

    init() {}

    init(nutrient: NutrientEntity) {
        self.nutrient = nutrient
    }
}

// MARK: - Timeline

struct NutrientEntry: TimelineEntry {
    let date: Date
    /// Nil before the phone has sent a day.
    let nutrient: WatchAppDay.Nutrient?
}

struct NutrientProvider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> NutrientEntry {
        NutrientEntry(date: .now, nutrient: WatchAppDay.demo().nutrientChoices.first)
    }

    func snapshot(for configuration: SelectNutrientIntent, in context: Context) async -> NutrientEntry {
        let day = (context.isPreview ? nil : WatchAppDayStore().load().display(on: .today)) ?? .demo()
        return NutrientEntry(date: .now, nutrient: Self.nutrient(for: configuration, in: day))
    }

    func timeline(for configuration: SelectNutrientIntent, in context: Context) async -> Timeline<NutrientEntry> {
        let entries = WatchAppDayStore().load().timeline(from: .now).map { moment in
            NutrientEntry(date: moment.date, nutrient: moment.day.flatMap { Self.nutrient(for: configuration, in: $0) })
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    /// The faces' complication list: one per nutrient, the diet's gaps first.
    func recommendations() -> [AppIntentRecommendation<SelectNutrientIntent>] {
        NutrientEntity.choices().map {
            AppIntentRecommendation(intent: SelectNutrientIntent(nutrient: $0), description: Text($0.name))
        }
    }

    /// The chosen nutrient, or the diet's top gap when none was chosen.
    private static func nutrient(for configuration: SelectNutrientIntent, in day: WatchAppDay) -> WatchAppDay.Nutrient? {
        configuration.nutrient.flatMap { day.nutrient(withId: $0.id) } ?? day.nutrientChoices.first
    }
}

// MARK: - Views

struct NutrientComplicationView: View {

    let nutrient: WatchAppDay.Nutrient?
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
        .complicationBackground(color)
    }

    private var progress: Double { min(nutrient?.progress ?? 0, 1) }
    private var color: Color { WatchStyle.progressColor(nutrient?.progress) }
    /// "62" for the circular gauge, where "%" doesn't fit.
    private var percentNumber: String {
        guard let value = nutrient?.progress else { return "–" }
        return "\(Int((value * 100).rounded()))"
    }

    private var circular: some View {
        Gauge(value: progress) {
            Text(nutrient?.shortName ?? "")
        } currentValueLabel: {
            Text(percentNumber)
                .minimumScaleFactor(0.6)
        }
        .gaugeStyle(.accessoryCircular)
        .tint(color)
        .accessibilityLabel(accessibilityText)
    }

    private var corner: some View {
        Text(nutrient?.percentText ?? "–")
            .font(.title3.weight(.semibold))
            .widgetCurvesContent()
            .widgetLabel {
                // The bar's start label holds about three characters: the short name ("Mg", "B12").
                Gauge(value: progress) {
                    Text(nutrient?.name ?? "")
                } currentValueLabel: {
                    Text("")
                } minimumValueLabel: {
                    Text(nutrient?.shortName ?? "")
                } maximumValueLabel: {
                    Text("")
                }
                .tint(color)
            }
            .accessibilityLabel(accessibilityText)
    }

    private var inline: some View {
        Text(nutrient.map { ComplicationText.nutrient($0) } ?? "Open on iPhone")
    }

    @ViewBuilder private var rectangular: some View {
        if let nutrient {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(nutrient.name)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    Text(nutrient.percentText)
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(color)
                        .widgetAccentable()
                }
                Text(nutrient.amountText)
                    .font(.footnote)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                ProgressView(value: progress)
                    .tint(color)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading) {
                Text("Nutrient")
                    .font(.headline)
                NoDayText()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var accessibilityText: String {
        guard let nutrient else { return "Nutrient" }
        return "\(nutrient.name): \(nutrient.amountText), \(nutrient.percentText)"
    }
}

#Preview(as: .accessoryRectangular) {
    NutrientComplication()
} timeline: {
    NutrientEntry(date: .now, nutrient: WatchAppDay.demo().nutrient(withId: "304"))
}
