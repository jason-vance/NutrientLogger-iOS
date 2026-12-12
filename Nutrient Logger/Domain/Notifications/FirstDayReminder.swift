//
//  FirstDayReminder.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 11/11/26.
//

import Foundation

/// The evening reminder for a new user who hasn't logged a full day yet. The first full day
/// (every meal they normally eat, see `FullLoggingDay`) is when the app names what their diet ran
/// short on, so until then the reminder points at that payoff instead of the usual "you haven't
/// logged since lunch".
enum FirstDayReminder {

    /// How many days after onboarding starts the reminder keeps steering toward a first full day,
    /// so someone who never logs a whole day doesn't hear about it forever.
    static let days = 7

    /// Whether a user is still working toward their first full day: within `days` of starting
    /// onboarding, with no full day so far. Users from before onboarding was timed (a start of 0)
    /// aren't new.
    static func applies(onboardingStartedAt: Double, hasHadFullDay: Bool, now: Date, calendar: Calendar = .current) -> Bool {
        guard !hasHadFullDay,
              let day = FirstFullDayTiming.dayNumber(onboardingStartedAt: onboardingStartedAt, now: now, calendar: calendar)
        else { return false }
        return day <= days
    }

    /// - Parameters:
    ///   - mealTimesLogged: Meals with something logged on the day the reminder fires.
    ///   - hasLoggedBefore: Whether anything was logged on an earlier day.
    ///   - diet: The diet picked during setup, named in the text ("your carnivore day").
    ///   - mealsPerDay: How many meals make a full day for this user. Three-meal days name the
    ///     meals still missing; one- and two-meal days can't, since any meal time counts.
    static func message(
        mealTimesLogged: Set<MealTime>,
        hasLoggedBefore: Bool,
        diet: NutritionDietPreset?,
        mealsPerDay: MealsPerDay
    ) -> NotificationPlanner.Message {
        // Supplements aren't a meal: a day with only supplements still asks for its meals.
        let mealTimesLogged = mealTimesLogged.filter(\.isMeal)
        let day = dayName(diet).map { "your \($0) day" } ?? "your day"
        let payoff = "to see which vitamins and minerals \(day) is short on."

        if mealTimesLogged.isEmpty && !hasLoggedBefore {
            return .init(
                title: "What did you eat today?",
                body: "Log a meal to see its vitamins and minerals, not just its calories."
            )
        }

        switch mealsPerDay {
        case .one:
            return .init(title: "One meal shows your gaps", body: "Log today's meal \(payoff)")
        case .two:
            if mealTimesLogged.isEmpty {
                return .init(title: "One full day shows your gaps", body: "Log both of today's meals \(payoff)")
            }
            return .init(title: "One meal to go", body: "Log your second meal \(payoff)")
        case .threeOrMore:
            let missing = FullLoggingDay.requiredMealTimes.filter { !mealTimesLogged.contains($0) }
            if mealTimesLogged.isEmpty || missing.isEmpty {
                return .init(
                    title: "One full day shows your gaps",
                    body: "Log breakfast, lunch and dinner today \(payoff)"
                )
            }
            return .init(
                title: missing.count == 1 ? "One meal to go" : "Finish today to see your gaps",
                body: "Log \(FirstDayRecap.naturalList(missing.map { $0.rawValue.lowercased() })) \(payoff)"
            )
        }
    }

    /// How the diet reads before "day". Nil for balanced, which needs no label.
    static func dayName(_ diet: NutritionDietPreset?) -> String? {
        switch diet {
        case .carnivore: "carnivore"
        case .ketoLowCarb: "keto"
        case .paleo: "paleo"
        case .plantBased: "plant-based"
        case .pescatarian: "pescatarian"
        case .balanced, nil: nil
        }
    }
}
