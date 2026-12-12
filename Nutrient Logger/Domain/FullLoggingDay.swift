//
//  FullLoggingDay.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 6/14/26.
//

import Foundation

/// How many meals the user eats on a normal day, asked during onboarding and changeable in
/// Nutrition Settings. Decides when a day of logging counts as full (see `FullLoggingDay`).
enum MealsPerDay: Int, CaseIterable, Identifiable, Codable, Sendable {
    case one = 1
    case two = 2
    case threeOrMore = 3

    var id: Int { rawValue }

    /// Three meals, which is also the rule everyone had before the question existed.
    static let `default`: MealsPerDay = .threeOrMore

    /// Short label on the answer's pill.
    var label: String {
        switch self {
        case .one: "1"
        case .two: "2"
        case .threeOrMore: "3 or more"
        }
    }

    /// The answer as the onboarding button reads it back, next to the diet and focus.
    var readBack: String {
        switch self {
        case .one: "1 meal"
        case .two: "2 meals"
        case .threeOrMore: "3+ meals"
        }
    }

    /// One-line "we heard you" copy shown under the question.
    var reflectBack: String {
        switch self {
        case .one: "One meal is a full day here. Log it and we'll show what the day ran short on."
        case .two: "Two meals make a full day here. Log both and we'll show what the day ran short on."
        case .threeOrMore: "Breakfast, lunch and dinner make a full day. Log all three and we'll show what it ran short on."
        }
    }
}

enum FullLoggingDay {

    /// The meal times a three-meal day needs food in. Snacks don't count toward it.
    static let requiredMealTimes: [MealTime] = [.breakfast, .lunch, .dinner]

    /// Whether a day with food logged under `mealTimes` is full for someone who eats `mealsPerDay`
    /// meals.
    ///
    /// Someone who eats once or twice a day needs that many meal times with food, whichever they
    /// are: a meal logged at 3 pm is filed under Afternoon Snack by default. Three meals keeps the
    /// original rule of breakfast, lunch and dinner. Supplements never count as a meal.
    static func isComplete(mealTimes: Set<MealTime>, mealsPerDay: MealsPerDay) -> Bool {
        let mealTimes = mealTimes.filter(\.isMeal)
        return switch mealsPerDay {
        case .one, .two: mealTimes.count >= mealsPerDay.rawValue
        case .threeOrMore: requiredMealTimes.allSatisfy(mealTimes.contains)
        }
    }

    /// Whether the foods logged on `date` make it a full day.
    static func isComplete(_ foods: [ConsumedFood], on date: SimpleDate, mealsPerDay: MealsPerDay) -> Bool {
        let loggedMealTimes = Set(
            foods
                .filter { $0.dateLogged == date }
                .map { $0.mealTime }
        )

        return isComplete(mealTimes: loggedMealTimes, mealsPerDay: mealsPerDay)
    }

    /// Whether any day before `date` was already full. Used to tell a user's very first full day
    /// from later ones, including for people who logged full days before this was measured.
    static func hasEarlierFullDay(_ foods: [ConsumedFood], before date: SimpleDate, mealsPerDay: MealsPerDay) -> Bool {
        let mealTimesByDate = Dictionary(grouping: foods.filter { $0.dateLogged < date }, by: \.dateLogged)
            .mapValues { Set($0.map(\.mealTime)) }
        return mealTimesByDate.values.contains { isComplete(mealTimes: $0, mealsPerDay: mealsPerDay) }
    }
}

/// "Done for today" on the Nutrition tab. The first-day recap waits for a full day, and a day
/// that doesn't fit the user's usual pattern never becomes one. So until the recap has been shown,
/// a day with food logged offers "Done for today? See what it was short on.", which shows the
/// recap whatever the meal count.
enum DoneForToday {

    /// The day the user said they were done with, as a `SimpleDate`. 0 until they've said so.
    static let dateKey = "doneForTodayDate"

    /// Offered on today's dashboard once something is logged, until the recap has been shown. A
    /// full day needs no button: its recap opens by itself.
    static func isOffered(
        isViewingToday: Bool,
        hasLoggedFoodToday: Bool,
        isFullLoggingDay: Bool,
        hasShownFirstDayRecap: Bool
    ) -> Bool {
        isViewingToday && hasLoggedFoodToday && !isFullLoggingDay && !hasShownFirstDayRecap
    }

    /// Whether the user said they were done with `date`. Such a day gets the next morning's
    /// nutrient tip like a full one: they've told us nothing more is coming.
    static func isDone(_ date: SimpleDate, doneDateRaw: Int) -> Bool {
        doneDateRaw > 0 && doneDateRaw == Int(date)
    }
}

/// How a user's first full day came about, sent with `first_full_day_logged`.
enum FirstFullDayCompletion: String {
    /// Every meal they normally eat had food in it.
    case meals
    /// They tapped "Done for today" on a day that didn't.
    case doneButton = "done_button"
}

/// How long a new user took to log their first full day, measured from when onboarding started.
/// Step one of the first-session plan: if this is days, not minutes, logging is too slow.
enum FirstFullDayTiming {

    static let loggedKey = "firstFullDayLogged"

    /// Whole minutes since onboarding started. Nil when the start wasn't recorded.
    static func minutes(onboardingStartedAt: Double, now: Date) -> Int? {
        guard onboardingStartedAt > 0 else { return nil }
        return max(0, Int((now.timeIntervalSince1970 - onboardingStartedAt) / 60))
    }

    /// 1 for the same calendar day onboarding started, 2 for the next day, and so on.
    static func dayNumber(onboardingStartedAt: Double, now: Date, calendar: Calendar = .current) -> Int? {
        guard onboardingStartedAt > 0 else { return nil }
        let start = calendar.startOfDay(for: Date(timeIntervalSince1970: onboardingStartedAt))
        let days = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: now)).day ?? 0
        return max(1, days + 1)
    }
}
