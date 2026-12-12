//
//  WatchAppDaySource.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import SwiftData
import SwinjectAutoregistration

/// Gathers what the Apple Watch's day needs from the app (today's foods and water, the user, the
/// Nutrition tab's settings, the water screen's amounts) and builds it with `WatchAppDayBuilder`.
@MainActor
enum WatchAppDaySource {

    /// Calories of a usual food at its usual amount, by `fdcId|amount|gramWeight`, so the database
    /// isn't asked again after every log.
    private static var usualCalorieCache: [String: Double] = [:]

    /// `aggregator` holds today's foods, as `DataController.updateDailySummary()` builds it.
    static func makeDay(
        aggregator: NutrientDataAggregator,
        context: ModelContext,
        defaults: UserDefaults = .standard
    ) -> WatchAppDay {
        let user = (swinjectContainer~>UserService.self).currentUser
        let rdiLibrary = swinjectContainer~>NutrientRdiLibrary.self
        let remoteDatabase = swinjectContainer~>RemoteDatabase.self
        let today = SimpleDate.today

        let vitaminIds = visibleIds(.vitamins, defaultOrder: DashboardVitaminsSection.orderedWhitelist, defaults: defaults)
        let mineralIds = visibleIds(.minerals, defaultOrder: DashboardMineralsSection.orderedWhitelist, defaults: defaults)
        var nutrients: [String: WatchAppDayBuilder.MeasuredNutrient] = [:]
        for id in vitaminIds + mineralIds {
            let pairs = aggregator.nutrientsByNutrientNumber[id] ?? []
            guard let nutrient = pairs.first?.nutrient ?? remoteDatabase.getNutrient(withId: id) else { continue }
            nutrients[id] = .init(
                name: FdcNutrientGroupMapper.nutrientDisplayNames[id] ?? nutrient.name,
                amount: pairs.reduce(0) { $0 + $1.nutrient.amount },
                unitName: nutrient.unitName
            )
        }

        let waterEntries = (try? context.fetch(FetchDescriptor<WaterEntry>(predicate: #Predicate { $0.date == today }))) ?? []
        let waterUnit = WaterUnit(rawValue: defaults.string(forKey: WaterUnit.appStorageKey) ?? "") ?? .cups
        let recentWater = RecentWaterAmounts(rawValue: defaults.string(forKey: RecentWaterAmounts.appStorageKey) ?? "")

        var usualCalories: [MealTime: Double] = [:]
        for usual in user.usuals {
            usualCalories[usual.mealTime, default: 0] += calories(of: usual, remoteDatabase: remoteDatabase)
        }

        return WatchAppDayBuilder(
            day: today,
            calories: aggregator.calories,
            carbs: aggregator.carbs,
            fat: aggregator.fat,
            protein: aggregator.protein,
            nutrients: nutrients,
            vitaminIds: vitaminIds,
            mineralIds: mineralIds,
            waterGrams: waterEntries.reduce(0) { $0 + $1.amountGrams } + aggregator.waterCups * 237,
            waterUnit: waterUnit,
            recentWaterAmounts: recentWater.quickLogAmounts(in: waterUnit),
            usuals: user.usuals,
            usualCalories: usualCalories,
            loggedMealTimes: Set(aggregator.foods.compactMap(\.mealTime)),
            user: user,
            rdiLibrary: rdiLibrary,
            handledRequestIds: HandledWatchRequests(rawValue: defaults.string(forKey: HandledWatchRequests.appStorageKey) ?? "").ids
        ).build()
    }

    private static func visibleIds(_ group: CustomizableNutrientGroup, defaultOrder: [String], defaults: UserDefaults) -> [String] {
        WatchAppDayBuilder.visibleIds(
            defaultOrder: defaultOrder,
            orderRaw: defaults.string(forKey: group.orderStorageKey) ?? "",
            hiddenRaw: defaults.string(forKey: group.hiddenStorageKey) ?? ""
        )
    }

    private static func calories(of usual: UsualFood, remoteDatabase: RemoteDatabase) -> Double {
        let key = "\(usual.fdcId)|\(usual.portionAmount)|\(usual.portionGramWeight)"
        if let cached = usualCalorieCache[key] { return cached }
        guard let food = try? remoteDatabase.getFood(String(usual.fdcId))?.applyingPortion(usual.portion) else { return 0 }
        let calories = food.nutrientGroups.flatMap(\.nutrients)
            .first { $0.fdcNumber == FdcNutrientGroupMapper.NutrientNumber_Energy_KCal }?.amount ?? 0
        usualCalorieCache[key] = calories
        return calories
    }
}
