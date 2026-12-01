//
//  WaterUnit.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 6/30/26.
//

import Foundation

enum WaterUnit: String, CaseIterable, Identifiable {
    case cups = "cups"
    case floz = "fl oz"
    case mL = "mL"

    var id: String { rawValue }

    static let appStorageKey = "preferredWaterUnit"

    private static let gramsPerCup: Double = 237
    private static let gramsPerFloz: Double = 29.5735

    func fromGrams(_ grams: Double) -> Double {
        switch self {
        case .cups: return grams / Self.gramsPerCup
        case .floz: return grams / Self.gramsPerFloz
        case .mL: return grams
        }
    }

    func toGrams(_ amount: Double) -> Double {
        switch self {
        case .cups: return amount * Self.gramsPerCup
        case .floz: return amount * Self.gramsPerFloz
        case .mL: return amount
        }
    }

    /// The default quick-log buttons: `amount` in this unit, its label, and the grams it logs.
    var quickLogAmounts: [(amount: Double, label: String, grams: Double)] {
        switch self {
        case .cups:  return [(1, "1 cup", 237), (2, "2 cups", 474), (4, "4 cups", 946)]
        case .floz:  return [(8, "8 fl oz", 237), (16, "16 fl oz", 473), (32, "32 fl oz", 946)]
        case .mL:    return [(250, "250 mL", 250), (500, "500 mL", 500), (1000, "1000 mL", 1000)]
        }
    }

    /// Whether a default quick-log button already logs `amount` of this unit.
    func isQuickLogAmount(_ amount: Double) -> Bool {
        quickLogAmounts.contains { $0.amount == amount }
    }

    /// The label for a quick-log button of `amount` in this unit, as typed: "1.5 cups", "12 fl oz".
    func quickLogLabel(_ amount: Double) -> String {
        let number = amount.formatted(maxDigits: 2)
        switch self {
        case .cups:  return amount == 1 ? "\(number) cup" : "\(number) cups"
        case .floz:  return "\(number) fl oz"
        case .mL:    return "\(number) mL"
        }
    }

    func formatted(_ grams: Double) -> String {
        let amount = fromGrams(grams)
        switch self {
        case .cups: return "\(amount.formatted(maxDigits: 1))"
        case .floz: return "\(amount.formatted(maxDigits: 0))"
        case .mL:   return "\(amount.formatted(maxDigits: 0))"
        }
    }

    func defaultGoalGrams(gender: Gender) -> Double {
        switch gender {
        case .male:             return 3700
        case .female, .unknown: return 2750
        }
    }
}
