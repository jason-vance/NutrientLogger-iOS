//
//  Usuals.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation

/// A food the user eats on a normal day, with its usual amount and meal. Picked during onboarding
/// ("Tap what you eat on a normal day") and offered back as a checklist when that meal is empty.
/// Saved with the user profile rather than in SwiftData: a usual isn't a log entry until it's logged.
struct UsualFood: Codable, Hashable, Identifiable {
    var fdcId: Int
    var name: String
    var portionAmount: Double
    var portionGramWeight: Double
    var portionName: String
    var mealTime: MealTime

    /// A food is a usual at most once per meal, but the same food can be a usual at several meals.
    var id: String { "\(mealTime.rawValue)|\(fdcId)" }

    init(fdcId: Int, name: String, portion: Portion, mealTime: MealTime) {
        self.fdcId = fdcId
        self.name = name
        self.portionAmount = portion.amount
        self.portionGramWeight = portion.gramWeight
        self.portionName = portion.name
        self.mealTime = mealTime
    }

    var portion: Portion {
        Portion(name: portionName, amount: portionAmount, gramWeight: portionGramWeight)
    }

    /// An unsaved log entry for `date`. The caller decides whether to insert it.
    func consumedFood(on date: SimpleDate) -> ConsumedFood {
        ConsumedFood(
            fdcId: fdcId,
            name: name,
            portionAmount: portionAmount,
            portionGramWeight: portionGramWeight,
            portionName: portionName,
            dateLogged: date,
            mealTime: mealTime
        )
    }
}

enum Usuals {

    /// The usuals for one meal, in the order they were added.
    static func foods(for mealTime: MealTime, in usuals: [UsualFood]) -> [UsualFood] {
        usuals.filter { $0.mealTime == mealTime }
    }

    /// The meals that have at least one usual, in meal order.
    static func mealTimes(in usuals: [UsualFood]) -> [MealTime] {
        Set(usuals.map(\.mealTime)).sorted()
    }

    /// Adds the food to its meal, or takes it out if it's already there: a tap on the onboarding grid.
    static func toggling(_ food: UsualFood, in usuals: [UsualFood]) -> [UsualFood] {
        if usuals.contains(where: { $0.id == food.id }) {
            return usuals.filter { $0.id != food.id }
        }
        return usuals + [food]
    }

    /// Unsaved log entries for every usual, dated `date`: what the onboarding report is drawn from.
    static func consumedFoods(_ usuals: [UsualFood], on date: SimpleDate) -> [ConsumedFood] {
        usuals.map { $0.consumedFood(on: date) }
    }

    /// Bumped whenever the usuals are saved, so the Nutrition tab re-reads them. The user profile
    /// isn't observable.
    static let changedAtKey = "usualsChangedAt"

    /// The usual with a new amount, in the same place in the list.
    static func settingAmount(_ amount: Double, of food: UsualFood, in usuals: [UsualFood]) -> [UsualFood] {
        usuals.map { usual in
            guard usual.id == food.id else { return usual }
            var changed = usual
            changed.portionAmount = amount
            return changed
        }
    }

    /// One-tap amounts for a usual's portion, with its own amount among them.
    static func amountOptions(for food: UsualFood) -> [Double] {
        amountOptions(for: food, including: food.portionAmount)
    }

    /// One-tap amounts for a usual's portion, with `amount` among them: the checklist's amount for
    /// this time can differ from the usual one.
    static func amountOptions(for food: UsualFood, including amount: Double) -> [Double] {
        Array(Set(LogPortionDefaults.quickAmounts(for: food.portion) + [food.portionAmount, amount])).sorted()
    }

    /// The last choice in an amount menu, for anything the one-tap amounts don't cover.
    static let customAmountTitle = "Custom amount"

    /// Under the custom amount field: what the typed number counts, in the portion's own words,
    /// e.g. `Eggs: how many “eggs”?`. USDA's unit names ("cups, cooked") read better quoted.
    static func customAmountMessage(foodName: String, portionName: String) -> String {
        let unit = LogPortionDefaults.pluralized(LogPortionDefaults.shortName(portionName), for: 2)
        return "\(foodName): how many “\(unit)”?"
    }

    // MARK: - Logging a usual meal

    /// "Log your usual breakfast", under an empty meal that has usuals.
    static func offerLabel(for mealTime: MealTime) -> String {
        "Log your usual \(mealTime.rawValue.lowercased())"
    }

    /// True when repeating the last time this meal was eaten would log the same foods as the
    /// usuals, so only one of the two is offered.
    static func isSameAsUsual(_ previous: [ConsumedFood], usualsAtMeal: [UsualFood]) -> Bool {
        !usualsAtMeal.isEmpty && Set(previous.map(\.fdcId)) == Set(usualsAtMeal.map(\.fdcId))
    }

    /// The checklist's button: "Log 3 foods", "Log 1 food", or "Pick a food" with nothing ticked.
    static func logButtonTitle(count: Int) -> String {
        switch count {
        case 0: "Pick a food"
        case 1: "Log 1 food"
        default: "Log \(count) foods"
        }
    }
}

/// One row of the "Log your usual breakfast" checklist: the usual, whether it's ticked, and the
/// amount to log this time. Changing the amount here doesn't change the usual.
struct UsualChoice: Identifiable, Equatable {
    let usual: UsualFood
    var isIncluded = true
    var amount: Double

    init(_ usual: UsualFood) {
        self.usual = usual
        self.amount = usual.portionAmount
    }

    var id: String { usual.id }

    var isEdited: Bool { amount != usual.portionAmount }

    var portion: Portion {
        Portion(name: usual.portionName, amount: amount, gramWeight: usual.portionGramWeight)
    }

    /// Every usual for the meal, all ticked at their usual amounts.
    static func all(for mealTime: MealTime, in usuals: [UsualFood]) -> [UsualChoice] {
        Usuals.foods(for: mealTime, in: usuals).map(UsualChoice.init)
    }

    /// Unsaved log entries for the ticked rows, at the amounts chosen, dated `date`.
    static func consumedFoods(_ choices: [UsualChoice], on date: SimpleDate) -> [ConsumedFood] {
        choices.filter(\.isIncluded).map { choice in
            var usual = choice.usual
            usual.portionAmount = choice.amount
            return usual.consumedFood(on: date)
        }
    }

    /// Ticked rows whose amount was changed, for analytics.
    static func editedCount(_ choices: [UsualChoice]) -> Int {
        choices.filter { $0.isIncluded && $0.isEdited }.count
    }
}
