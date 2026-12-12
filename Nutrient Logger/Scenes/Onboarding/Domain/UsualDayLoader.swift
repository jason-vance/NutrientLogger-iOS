//
//  UsualDayLoader.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation

/// Turns the foods picked on onboarding's usual-day grid into what the result step shows: the
/// foods with their portions applied, the meals they make, and the gaps the day runs short on.
/// Nothing here is saved; the picks themselves are saved as `User.usuals`.
enum UsualDayLoader {

    /// A sexless ~30-year-old adult used only to resolve reference targets, so percentages show
    /// before the user has entered a profile. `.unknown` sex matches any life-stage entry (see
    /// `LifeStageNutrientRdi.matches`), so no sex is assumed. Never saved.
    static let referenceUser = User(
        gender: .unknown,
        birthdate: SimpleDate(year: 1995, month: 6, day: 15)
    )

    /// What the result step shows, and the gaps the steps after it speak to.
    struct Day {
        let foods: [FoodItem]
        let consumed: [ConsumedFood]
        let meals: [DashboardMealList.Meal]
        let report: UsualDayReport

        static var empty: Day {
            Day(foods: [], consumed: [], meals: [], report: UsualDayReport(gaps: []))
        }
    }

    /// Scores the picks for the result step. The database reads and the gap check run in a
    /// background task, so the "Checking your day…" button keeps animating instead of freezing.
    /// The meals' model objects are made back on the main actor, where the views read them.
    @MainActor static func load(
        _ usuals: [UsualFood],
        diet: NutritionDietPreset,
        rdiLibrary: NutrientRdiLibrary,
        remoteDatabase: RemoteDatabase
    ) async -> Day {
        let (foods, report) = await Task.detached(priority: .userInitiated) {
            (
                UsualDayLoader.foodItems(for: usuals, remoteDatabase: remoteDatabase),
                UsualDayLoader.report(for: usuals, diet: diet, rdiLibrary: rdiLibrary, remoteDatabase: remoteDatabase)
            )
        }.value
        // In-memory only, never inserted into a SwiftData context: they drive the same meal and
        // nutrient views the Nutrition tab uses.
        let consumed = Usuals.consumedFoods(usuals, on: .today)
        // Only meals that have food: a usual day shouldn't show empty snack rows.
        let meals = DashboardMealList.from(consumed).filter { !$0.foods.isEmpty }
        return Day(foods: foods, consumed: consumed, meals: meals, report: report)
    }

    /// Starts reading what the usual-day check needs while the user is still answering
    /// questions: every grid food, and the serving table gap suggestions are measured against
    /// (77 foods, read once per launch). A cold read is what the check would otherwise wait on.
    static func warmUp(remoteDatabase: RemoteDatabase) {
        Task.detached(priority: .userInitiated) {
            for food in UsualDayFoods.all {
                _ = try? remoteDatabase.getFood(String(food.fdcId))
            }
            GapFoodSuggester.shared.prepare(remoteDatabase: remoteDatabase)
        }
    }

    /// The picks as foods with their portions applied, in pick order.
    private static func foodItems(for usuals: [UsualFood], remoteDatabase: RemoteDatabase) -> [FoodItem] {
        usuals.compactMap { usual in
            guard let base = try? remoteDatabase.getFood(String(usual.fdcId)),
                  var food = try? base.applyingPortion(usual.portion) else { return nil }
            food.mealTime = usual.mealTime
            food.dateLogged = .today
            return food
        }
    }

    /// Reads the food database, so `load` runs it in a background task.
    private static func report(
        for usuals: [UsualFood],
        diet: NutritionDietPreset,
        rdiLibrary: NutrientRdiLibrary,
        remoteDatabase: RemoteDatabase
    ) -> UsualDayReport {
        var user = referenceUser
        // Gap food suggestions follow the diet.
        user.dietPreset = diet
        let results = DashboardWeeklyNutrientWatchSection.computeWeeklyWatch(
            entries: usuals.map { .init(fdcId: $0.fdcId, portion: $0.portion, dateLogged: .today) },
            ratios: [],
            user: user,
            rdiLibrary: rdiLibrary,
            remoteDatabase: remoteDatabase
        )
        return UsualDayReport(gaps: results.deficiencies.map {
            UsualDayReport.Gap(id: $0.id, name: $0.name, percentOfGoal: $0.percentage)
        })
    }
}
