//
//  ScreenshotScene.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 11/6/26.
//

import Foundation
import SwiftUI

/// Opens a screen that normally takes setup, for App Store screenshots. Only in screenshot mode:
///
///     -screenshots -screenshotScene firstDayRecap -screenshotDiet carnivore
///     -screenshots -screenshotScene personalize -screenshotDiet carnivore
///     -screenshots -screenshotScene usualDayResult -screenshotDiet carnivore
///     -screenshots -screenshotScene supplementForm
///     -screenshots -screenshotScene foodDetails
///     -screenshots -screenshotScene logMeal
///     -screenshots -screenshotScene customFood
///     -screenshots -screenshotScene editMeal
///     -screenshots -screenshotScene logWeight
///     -screenshots -screenshotScene weeklyWatch
///     -screenshots -screenshotScene vitamins
///     -screenshots -screenshotScene body
///     -screenshots -screenshotScene profile
///     -screenshots -screenshotScene nutritionSettings
///     -screenshots -screenshotScene nutrientLibrary
///     -screenshots -screenshotScene search
///
/// `firstDayRecap` shows the recap for the diet's onboarding demo day. `personalize` shows the
/// onboarding diet question with the diet picked. `usualDayResult` shows onboarding's "a day like
/// this runs short on…" report for a typical day of the diet's grid foods. `supplementForm` shows the custom
/// food form for a new supplement. The diet defaults to carnivore. `foodDetails`
/// and `logMeal` push the logging screens for a sample food and a sample saved meal.
/// `weeklyWatch` and `vitamins` scroll the dashboard to that card, `profile` scrolls to the
/// Apple Health row, and `body` and `profile` open those tabs.
enum ScreenshotScene: String {
    case firstDayRecap
    case personalize
    case usualDayResult
    case supplementForm
    case foodDetails
    case logMeal
    case customFood
    case editMeal
    case logWeight
    case weeklyWatch
    case vitamins
    case body
    case profile
    case nutritionSettings
    case nutrientLibrary
    case search

    /// "Soft drink, cola, diet", a food with several portion sizes.
    static let sampleFoodFdcId = 1104312

    static var current: ScreenshotScene? {
        guard DataController.isScreenshots else { return nil }
        return UserDefaults.standard.string(forKey: "screenshotScene").flatMap(ScreenshotScene.init(rawValue:))
    }

    static var diet: NutritionDietPreset? {
        guard DataController.isScreenshots else { return nil }
        return UserDefaults.standard.string(forKey: "screenshotDiet").flatMap(NutritionDietPreset.init(rawValue:))
    }

    /// Scroll ids for the scenes that show a card further down a screen.
    static let weeklyWatchId = "screenshot.weeklyWatch"
    static let vitaminsId = "screenshot.vitamins"
    static let profileDataId = "screenshot.profileData"

    private var scrollTarget: String? {
        switch self {
        case .weeklyWatch: Self.weeklyWatchId
        case .vitamins: Self.vitaminsId
        case .profile: Self.profileDataId
        default: nil
        }
    }

    /// Scrolls to the current scene's card, if it has one, once the screen has loaded its data.
    @MainActor static func scrollIfNeeded(_ proxy: ScrollViewProxy) async {
        guard let target = current?.scrollTarget else { return }
        try? await Task.sleep(for: .seconds(1.5))
        proxy.scrollTo(target, anchor: .top)
    }

    /// A typical usual day for the diet, from the onboarding grid's foods, by meal. The report
    /// it gets is whatever the gap check says about these foods.
    static var demoUsuals: [UsualFood] {
        let diet = diet ?? .carnivore
        let picks: [(MealTime, [String])] = switch diet {
        case .carnivore: [(.breakfast, ["Eggs", "Bacon"]), (.lunch, ["Ground beef", "Cheddar"]), (.dinner, ["Steak", "Salmon"])]
        case .ketoLowCarb: [(.breakfast, ["Eggs", "Bacon"]), (.lunch, ["Chicken", "Salad", "Avocado"]), (.dinner, ["Salmon", "Broccoli"])]
        case .paleo: [(.breakfast, ["Eggs", "Blueberries"]), (.lunch, ["Chicken", "Salad"]), (.dinner, ["Steak", "Sweet potato"])]
        case .plantBased: [(.breakfast, ["Oatmeal", "Banana"]), (.lunch, ["Lentils", "Salad"]), (.dinner, ["Tofu", "Rice"])]
        case .pescatarian: [(.breakfast, ["Eggs", "Greek yogurt"]), (.lunch, ["Tuna", "Salad"]), (.dinner, ["Salmon", "Rice"])]
        case .balanced: [(.breakfast, ["Eggs", "Toast"]), (.lunch, ["Chicken", "Salad"]), (.dinner, ["Pasta", "Broccoli"])]
        }
        let allowed = GapFoods.allowedKinds(for: diet)
        let foods = UsualDayFoods.all.filter { allowed.contains($0.kind) }
        return picks.flatMap { meal, names in
            names.compactMap { name in
                foods.first { $0.name == name }.map { UsualDayFoods.usualFood($0, at: meal) }
            }
        }
    }

    /// The diet's demo day as logged foods for today.
    static var demoDayFoods: [ConsumedFood] {
        (diet ?? .carnivore).demoDay.map {
            ConsumedFood(
                fdcId: $0.fdcId,
                name: "",
                portionAmount: 1,
                portionGramWeight: $0.gramWeight,
                portionName: "serving",
                dateLogged: .today,
                mealTime: $0.mealTime
            )
        }
    }
}
