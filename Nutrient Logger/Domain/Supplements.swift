//
//  Supplements.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// One supplement in the user's daily stack: which custom food (made with "This is a supplement")
/// and how many doses of its serving unit are usually taken ("2 capsules").
struct SupplementDose: Codable, Hashable, Identifiable {
    var customFoodId: Int
    var doses: Double

    var id: Int { customFoodId }
}

/// The daily supplement stack, kept with the user profile, and how supplements show up next to
/// food. Supplements are logged under `MealTime.supplements`.
enum Supplements {

    /// Bumped when the stack is saved, so the Nutrition tab (which can't observe the user profile)
    /// re-reads it.
    static let changedAtKey = "supplementStackChangedAt"

    static let doseOptions: [Double] = [0.5, 1, 1.5, 2, 3, 4]

    /// The units on supplement labels, as one-tap pills in the custom food form.
    static let doseUnits = ["capsule", "tablet", "softgel", "gummy", "scoop", "drop", "serving"]

    /// A dose's weight barely matters: it only stands in for how much of the day's food a
    /// supplement is. A gram keeps a pill from looking like a meal.
    static let defaultGramWeight = 1.0

    /// The stack in order, with each entry's food. Entries whose food was deleted or is no longer
    /// a supplement are left out.
    static func items(in stack: [SupplementDose], foods: [CustomFood]) -> [(food: CustomFood, dose: SupplementDose)] {
        let byId = Dictionary(foods.map { ($0.customFoodId, $0) }, uniquingKeysWith: { first, _ in first })
        return stack.compactMap { dose in
            guard let food = byId[dose.customFoodId], food.isSupplement, !food.isArchived else { return nil }
            return (food, dose)
        }
    }

    /// Supplement foods that aren't in the stack, by name.
    static func others(in stack: [SupplementDose], foods: [CustomFood]) -> [CustomFood] {
        let inStack = Set(stack.map(\.customFoodId))
        return foods
            .filter { $0.isSupplement && !$0.isArchived && !inStack.contains($0.customFoodId) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Adds a supplement to the end of the stack at one dose, or does nothing if it's there.
    static func adding(_ customFoodId: Int, to stack: [SupplementDose]) -> [SupplementDose] {
        guard !stack.contains(where: { $0.customFoodId == customFoodId }) else { return stack }
        return stack + [SupplementDose(customFoodId: customFoodId, doses: 1)]
    }

    static func removing(_ customFoodId: Int, from stack: [SupplementDose]) -> [SupplementDose] {
        stack.filter { $0.customFoodId != customFoodId }
    }

    /// Changes the usual dose, keeping the stack's order.
    static func setting(doses: Double, for customFoodId: Int, in stack: [SupplementDose]) -> [SupplementDose] {
        stack.map { $0.customFoodId == customFoodId ? SupplementDose(customFoodId: customFoodId, doses: doses) : $0 }
    }

    /// The dose choices for a menu, with the current one among them.
    static func doseOptions(including doses: Double) -> [Double] {
        Array(Set(doseOptions + [doses])).sorted()
    }

    /// "2 capsules", "1 tablet", "½ scoop". The dose units are made plural; a unit typed in is
    /// left as it is.
    static func doseText(_ doses: Double, unit: String) -> String {
        let unit = doses > 1 && doseUnits.contains(unit)
            ? (unit.hasSuffix("y") ? unit.dropLast() + "ies" : unit + "s")
            : unit
        return LogPortionDefaults.label(for: doses) + " " + unit
    }

    /// "Log 3 supplements"
    static func logButtonTitle(count: Int) -> String {
        switch count {
        case 0: "Pick a supplement"
        case 1: "Log 1 supplement"
        default: "Log \(count) supplements"
        }
    }

    /// Shown under an empty Supplements card when there's a stack to log.
    static let offerLabel = "Log your supplements"
}

/// How much of a nutrient came from food and how much from supplements, for the nutrient
/// screen's "38% of your goal from food, 100% from supplements".
struct SupplementSplit: Equatable {
    let fromFood: Double
    let fromSupplements: Double

    init(fromFood: Double, fromSupplements: Double) {
        self.fromFood = fromFood
        self.fromSupplements = fromSupplements
    }

    /// Splits the day's amounts by meal time: anything logged under Supplements is supplements.
    init(_ pairs: [NutrientFoodPair]) {
        var food = 0.0
        var supplements = 0.0
        for pair in pairs {
            if (pair.food.mealTime ?? pair.nutrient.mealTime) == .supplements {
                supplements += pair.nutrient.amount
            } else {
                food += pair.nutrient.amount
            }
        }
        self.init(fromFood: food, fromSupplements: supplements)
    }

    var hasSupplements: Bool { fromSupplements > 0 }

    /// "38% of your goal from food, 100% from supplements", or with no goal,
    /// "12 mcg from food, 25 mcg from supplements". Nil when nothing came from supplements.
    func text(goal: Double?, unit: String) -> String? {
        guard hasSupplements else { return nil }
        if let goal, goal > 0 {
            let food = Int((fromFood / goal * 100).rounded())
            let supplements = Int((fromSupplements / goal * 100).rounded())
            return "\(food)% of your goal from food, \(supplements)% from supplements"
        }
        return "\(fromFood.formatted(maxDigits: 2)) \(unit) from food, \(fromSupplements.formatted(maxDigits: 2)) \(unit) from supplements"
    }
}
