//
//  RecentWaterAmounts.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/1/26.
//

import Foundation

/// Water amounts the user typed into "Log Water", newest first, each in the unit it was typed in.
/// The water screen turns the latest few into a second row of quick-log buttons, skipping amounts
/// the default buttons already cover.
///
/// Stored under `appStorageKey` as `unit:amount` pairs joined by commas ("fl oz:12.0,mL:330.0").
/// The Android app uses the same key and format.
struct RecentWaterAmounts: Equatable {

    struct Entry: Equatable {
        let amount: Double
        let unit: WaterUnit
    }

    static let appStorageKey = "recentWaterAmounts"
    /// How many recent quick-log buttons there are, one under each default button.
    static let buttonCount = 3
    /// How many typed amounts are remembered, across all units.
    static let storedCount = 10

    private(set) var entries: [Entry]

    init(entries: [Entry] = []) {
        self.entries = entries
    }

    init(rawValue: String) {
        entries = rawValue.split(separator: ",").compactMap { token in
            let parts = token.split(separator: ":", maxSplits: 1)
            guard parts.count == 2,
                  let unit = WaterUnit(rawValue: String(parts[0])),
                  let amount = Double(parts[1]),
                  amount > 0, amount.isFinite
            else { return nil }
            return Entry(amount: amount, unit: unit)
        }
    }

    var rawValue: String {
        entries.map { "\($0.unit.rawValue):\($0.amount)" }.joined(separator: ",")
    }

    /// Remembers an amount the user typed, moving it to the front if it's already there. Amounts a
    /// default button covers aren't remembered, since they'd never get a button of their own.
    func recording(_ amount: Double, in unit: WaterUnit) -> RecentWaterAmounts {
        guard amount > 0, amount.isFinite, !unit.isQuickLogAmount(amount) else { return self }
        let entry = Entry(amount: amount, unit: unit)
        let others = entries.filter { $0 != entry }
        return RecentWaterAmounts(entries: Array(([entry] + others).prefix(Self.storedCount)))
    }

    /// The amounts for the recent quick-log buttons in `unit`, newest first: only amounts typed in
    /// that unit, never one a default button covers, and no repeats.
    func quickLogAmounts(in unit: WaterUnit) -> [Double] {
        var amounts: [Double] = []
        for entry in entries where entry.unit == unit {
            guard !unit.isQuickLogAmount(entry.amount), !amounts.contains(entry.amount) else { continue }
            amounts.append(entry.amount)
            if amounts.count == Self.buttonCount { break }
        }
        return amounts
    }
}
