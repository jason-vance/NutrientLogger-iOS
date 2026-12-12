//
//  DailySummary.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 1/16/26.
//

import Foundation
import SwiftData

@Model
class DailySummary: Identifiable {
    
    @Attribute(.unique) var date: Date
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var waterGrams: Double = 0

    init(date: Date, calories: Double, protein: Double, carbs: Double, fat: Double, waterGrams: Double = 0) {
        self.date = date
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.waterGrams = waterGrams
    }
}

extension DailySummary {

    /// The summary to show for `day`: the newest one dated that day, or nil when nothing has been
    /// logged that day yet, so a widget shows zeros at midnight rather than yesterday's totals.
    /// Before 4.8 a summary was added after every log, so one day can still have several.
    static func choose(for day: Date, in summaries: [DailySummary], calendar: Calendar = .current) -> DailySummary? {
        summaries
            .filter { calendar.isDate($0.date, inSameDayAs: day) }
            .max { $0.date < $1.date }
    }

    /// When a summary for `day` is stored: the start of that day, so there's one per day.
    static func storageDate(for day: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: day)
    }
}
