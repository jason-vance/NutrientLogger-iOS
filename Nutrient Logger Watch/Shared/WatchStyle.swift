//
//  WatchStyle.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI

/// Colors and number formats the watch app and its complications share, matching the iPhone app:
/// the meal card's macro colors, the calorie flame, water blue.
enum WatchStyle {
    static let carbs = Color.indigo
    static let fat = Color.red
    static let protein = Color.green
    static let calories = Color.orange
    static let water = Color.blue

    /// The Nutrition tab's progress colors: green at the goal, then blue, orange, red.
    static func progressColor(_ progress: Double?) -> Color {
        guard let progress else { return .blue }
        if progress >= 1 { return .green }
        if progress >= 0.67 { return .blue }
        if progress >= 0.33 { return .orange }
        return .red
    }

    /// "1,420"
    static func whole(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    /// "62%"
    static func percent(_ progress: Double) -> String {
        "\(Int((progress * 100).rounded()))%"
    }
}

extension WatchAppDay.Water {

    var waterUnit: WaterUnit { WaterUnit(rawValue: unit) ?? .cups }

    /// "5" for 5 cups, in the user's unit.
    var amountText: String { waterUnit.formatted(grams) }

    /// "5 of 11.6 cups"
    var progressText: String {
        "\(waterUnit.formatted(grams)) of \(waterUnit.formatted(goalGrams)) \(waterUnit.rawValue)"
    }
}
