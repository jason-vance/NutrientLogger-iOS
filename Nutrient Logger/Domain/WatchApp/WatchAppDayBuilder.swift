//
//  WatchAppDayBuilder.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// Puts together the day the iPhone sends to the Apple Watch, from values the phone already has:
/// today's totals, the user's goals and targets, the Nutrition tab's nutrient order, the water
/// screen's quick amounts and the usual meals. Pure, so it can be tested; `WatchAppDaySource`
/// gathers the inputs in the app.
struct WatchAppDayBuilder {

    /// A nutrient's name, today's amount and the unit that amount is in (the food database's).
    struct MeasuredNutrient: Equatable {
        var name: String
        var amount: Double
        var unitName: String
    }

    var day: SimpleDate
    var calories: Double
    var carbs: Double
    var fat: Double
    var protein: Double
    /// Today's amounts by FDC nutrient number, for at least every id in `vitaminIds` and
    /// `mineralIds` (0 for the ones nothing today has). Ids without an entry are left out.
    var nutrients: [String: MeasuredNutrient]
    /// The vitamins and minerals the Nutrition tab shows, in its order (see `visibleIds`).
    var vitaminIds: [String]
    var mineralIds: [String]
    var waterGrams: Double
    var waterUnit: WaterUnit
    /// The amounts the user typed last on the water screen, in `waterUnit`, newest first.
    var recentWaterAmounts: [Double]
    var usuals: [UsualFood]
    /// Each usual meal's calories at its usual amounts.
    var usualCalories: [MealTime: Double]
    /// Meals with something logged today.
    var loggedMealTimes: Set<MealTime>
    var user: User
    var rdiLibrary: NutrientRdiLibrary
    var sentAt: Date = .now
    /// The watch requests the phone has logged, newest last.
    var handledRequestIds: [UUID] = []

    /// How many gaps the watch gets.
    static let gapCount = 3

    /// The most quick water amounts the watch shows.
    static let maxQuickAmounts = 6

    /// How many handled request ids travel with the day: more than the watch could send between
    /// two days.
    static let handledRequestCount = 20

    func build() -> WatchAppDay {
        let dietGapIds = Set(user.dietPreset.map { Array($0.promotedNutrients.values.joined()) } ?? [])
        let vitamins = vitaminIds.compactMap { nutrient($0, dietGapIds: dietGapIds) }
        let minerals = mineralIds.compactMap { nutrient($0, dietGapIds: dietGapIds) }
        return WatchAppDay(
            day: day,
            calories: .init(amount: calories, goal: user.calorieGoal ?? NutrientGoalDefaults.defaultCalorieGoal(for: user)),
            carbs: .init(amount: carbs, goal: user.carbsGoalGrams ?? NutrientGoalDefaults.defaultCarbsGoal(for: user)),
            fat: .init(amount: fat, goal: user.fatGoalGrams ?? NutrientGoalDefaults.defaultFatGoal(for: user)),
            protein: .init(amount: protein, goal: user.proteinGoalGrams ?? NutrientGoalDefaults.defaultProteinGoal(for: user)),
            water: water,
            vitamins: vitamins,
            minerals: minerals,
            gapIds: Self.gapIds(in: vitamins + minerals, hasLoggedAnything: hasLoggedAnything(vitamins + minerals)),
            usualMeals: usualMeals,
            sentAt: sentAt,
            handledRequestIds: Array(handledRequestIds.suffix(Self.handledRequestCount))
        )
    }

    // MARK: - Nutrients

    private func nutrient(_ id: String, dietGapIds: Set<String>) -> WatchAppDay.Nutrient? {
        guard let measured = nutrients[id] else { return nil }
        let unit = WeightUnit.unitFrom(measured.unitName, id)
        var target = 0.0
        if let rdi = NutrientGoalDefaults.effectiveRdi(for: id, user: user, rdiLibrary: rdiLibrary) {
            target = rdi.unit == unit ? rdi.recommendedAmount : rdi.convertedTo(unit).recommendedAmount
        }
        return WatchAppDay.Nutrient(
            id: id,
            name: measured.name,
            amount: measured.amount,
            unit: measured.unitName,
            target: target.isFinite ? target : 0,
            isDietGap: dietGapIds.contains(id)
        )
    }

    private func hasLoggedAnything(_ nutrients: [WatchAppDay.Nutrient]) -> Bool {
        calories > 0 || nutrients.contains { $0.amount > 0 }
    }

    /// The lowest nutrients against their targets, lowest first; a diet gap goes first on a tie.
    /// Only nutrients under their target count, and none until something is logged.
    static func gapIds(in nutrients: [WatchAppDay.Nutrient], hasLoggedAnything: Bool) -> [String] {
        guard hasLoggedAnything else { return [] }
        let candidates = nutrients.enumerated().compactMap { index, nutrient -> (Int, WatchAppDay.Nutrient, Double)? in
            guard let progress = nutrient.progress, progress < 1 else { return nil }
            return (index, nutrient, progress)
        }
        return candidates
            .sorted { lhs, rhs in
                if lhs.2 != rhs.2 { return lhs.2 < rhs.2 }
                if lhs.1.isDietGap != rhs.1.isDietGap { return lhs.1.isDietGap }
                return lhs.0 < rhs.0
            }
            .prefix(gapCount)
            .map(\.1.id)
    }

    /// The nutrient ids a Nutrition tab section shows, in its order: the user's own order if they
    /// set one (`orderRaw`, comma-separated), else the section's default, minus any they hid.
    static func visibleIds(defaultOrder: [String], orderRaw: String, hiddenRaw: String) -> [String] {
        let hidden = Set(hiddenRaw.split(separator: ",").map(String.init))
        let order = orderRaw.isEmpty ? defaultOrder : orderRaw.split(separator: ",").map(String.init)
        return order.filter { !hidden.contains($0) }
    }

    // MARK: - Water

    private var water: WatchAppDay.Water {
        let goal = user.waterGoalGrams
            ?? rdiLibrary.getRdis(FdcNutrientGroupMapper.NutrientNumber_Water)?.getRdi(user)?.recommendedAmount
            ?? waterUnit.defaultGoalGrams(gender: user.gender)
        let defaults = waterUnit.quickLogAmounts.map { WatchAppDay.Water.QuickAmount(label: $0.label, grams: $0.grams) }
        let recents = recentWaterAmounts
            .filter { !waterUnit.isQuickLogAmount($0) }
            .map { WatchAppDay.Water.QuickAmount(label: waterUnit.quickLogLabel($0), grams: waterUnit.toGrams($0)) }
        return WatchAppDay.Water(
            grams: waterGrams,
            goalGrams: goal,
            unit: waterUnit.rawValue,
            quickAmounts: Array((defaults + recents).prefix(Self.maxQuickAmounts))
        )
    }

    // MARK: - Usual meals

    private var usualMeals: [WatchAppDay.UsualMeal] {
        Usuals.mealTimes(in: usuals).map { mealTime in
            WatchAppDay.UsualMeal(
                mealTime: mealTime.rawValue,
                foodNames: Usuals.foods(for: mealTime, in: usuals).map(\.name),
                calories: usualCalories[mealTime] ?? 0,
                isLoggedToday: loggedMealTimes.contains(mealTime)
            )
        }
    }
}
