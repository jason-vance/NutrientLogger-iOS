//
//  UsualDayFoods.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation

/// The foods on onboarding's "Tap what you eat on a normal day" grid, and the rules for picking
/// them. Everyday foods at a typical portion, so a few taps give a fair estimate of a usual day.
/// `GapFoods.pool` isn't used here: it's built to close gaps (liver, sardines, Brazil nuts), not to
/// describe what most people eat. Anything missing is found with search.
enum UsualDayFoods {

    struct Food: Equatable, Identifiable {
        let fdcId: Int
        /// Tile label: "Eggs".
        let name: String
        let emoji: String
        /// Under the name: "3 scrambled".
        let serving: String
        /// One of the bundled database's own portions for the food, so editing it later shows
        /// the same choices as logging it.
        let portion: Portion
        let kind: GapFoods.Kind

        var id: Int { fdcId }
    }

    /// Fits on the screen with a little scrolling, three across.
    static let maxShown = 18
    /// Fewer than this says too little about a day to estimate from.
    static let minimumPicks = 3

    /// The meals a food can be added to. Snacks are saved as the afternoon snack.
    static let meals: [MealTime] = [.breakfast, .lunch, .dinner, .afternoonSnack]

    static func label(for meal: MealTime) -> String {
        switch meal {
        case .afternoonSnack, .morningSnack, .eveningSnack: "Snacks"
        default: meal.rawValue
        }
    }

    /// The meal the picker starts on: the first meal of the day for most, the one meal someone
    /// who eats once most likely has.
    static func startingMeal(for mealsPerDay: MealsPerDay) -> MealTime {
        switch mealsPerDay {
        case .one: .dinner
        case .two: .lunch
        case .threeOrMore: .breakfast
        }
    }

    /// The grid for a diet, in list order: the everyday foods first, then the extras that fill
    /// in for diets that leave many of them out.
    static func grid(for diet: NutritionDietPreset?, from foods: [Food] = all) -> [Food] {
        let allowed = GapFoods.allowedKinds(for: diet)
        return Array(foods.filter { allowed.contains($0.kind) }.prefix(maxShown))
    }

    static func usualFood(_ food: Food, at meal: MealTime) -> UsualFood {
        UsualFood(fdcId: food.fdcId, name: food.name, portion: food.portion, mealTime: meal)
    }

    /// "Pick at least 3 foods (1 so far)" until there are enough, then "4 foods picked".
    static func pickCountText(_ count: Int) -> String {
        if count < minimumPicks {
            return "Pick at least \(minimumPicks) foods (\(count) so far)"
        }
        return "\(count) foods picked"
    }

    static let all: [Food] = [
        // Everyday foods, as in the onboarding mockup.
        Food(fdcId: 1100236, name: "Eggs", emoji: "🍳", serving: "3 scrambled",
             portion: Portion(name: "egg", amount: 3, gramWeight: 55), kind: .egg),
        Food(fdcId: 1098172, name: "Steak", emoji: "🥩", serving: "6 oz",
             portion: Portion(name: "oz, boneless, cooked, lean only", amount: 6, gramWeight: 28.35), kind: .meat),
        Food(fdcId: 1098445, name: "Chicken", emoji: "🍗", serving: "1 breast",
             portion: Portion(name: "medium breast", amount: 1, gramWeight: 120), kind: .meat),
        Food(fdcId: 1098965, name: "Salmon", emoji: "🐟", serving: "1 fillet",
             portion: Portion(name: "small fillet", amount: 1, gramWeight: 170), kind: .seafood),
        Food(fdcId: 1101580, name: "Oatmeal", emoji: "🥣", serving: "1 cup",
             portion: Portion(name: "cup, cooked", amount: 1, gramWeight: 240), kind: .grain),
        Food(fdcId: 1100438, name: "Lentils", emoji: "🫘", serving: "1 cup",
             portion: Portion(name: "cup", amount: 1, gramWeight: 185), kind: .legume),
        Food(fdcId: 1103172, name: "Broccoli", emoji: "🥦", serving: "1 cup",
             portion: Portion(name: "cup", amount: 1, gramWeight: 155), kind: .vegetable),
        Food(fdcId: 1102652, name: "Avocado", emoji: "🥑", serving: "½",
             portion: Portion(name: "fruit", amount: 0.5, gramWeight: 150), kind: .avocado),
        Food(fdcId: 1103235, name: "Sweet potato", emoji: "🍠", serving: "1 medium",
             portion: Portion(name: "medium", amount: 1, gramWeight: 150), kind: .starchyVegetable),
        Food(fdcId: 1102702, name: "Blueberries", emoji: "🫐", serving: "1 cup",
             portion: Portion(name: "cup", amount: 1, gramWeight: 150), kind: .berry),
        Food(fdcId: 1098007, name: "Cheddar", emoji: "🧀", serving: "2 slices",
             portion: Portion(name: "slice", amount: 2, gramWeight: 21), kind: .dairy),
        Food(fdcId: 1097562, name: "Greek yogurt", emoji: "🥄", serving: "1 container",
             portion: Portion(name: "6 oz container", amount: 1, gramWeight: 170), kind: .dairy),
        Food(fdcId: 1100622, name: "Toast", emoji: "🍞", serving: "2 slices",
             portion: Portion(name: "medium or regular slice", amount: 2, gramWeight: 25), kind: .grain),
        Food(fdcId: 1101529, name: "Pasta", emoji: "🍝", serving: "2 cups",
             portion: Portion(name: "cup, cooked", amount: 2, gramWeight: 140), kind: .grain),
        Food(fdcId: 1100507, name: "Almonds", emoji: "🥜", serving: "1 oz",
             portion: Portion(name: "oz", amount: 1, gramWeight: 28.35), kind: .nut),
        Food(fdcId: 1102653, name: "Banana", emoji: "🍌", serving: "1",
             portion: Portion(name: "banana", amount: 1, gramWeight: 126), kind: .fruit),
        Food(fdcId: 1103399, name: "Salad", emoji: "🥗", serving: "2 cups",
             portion: Portion(name: "cup", amount: 2, gramWeight: 73), kind: .vegetable),
        Food(fdcId: 1101625, name: "Rice", emoji: "🍚", serving: "1 cup",
             portion: Portion(name: "cup, cooked", amount: 1, gramWeight: 158), kind: .grain),

        // Extras, so carnivore, keto, paleo and plant-based grids aren't half empty.
        Food(fdcId: 1098315, name: "Bacon", emoji: "🥓", serving: "3 slices",
             portion: Portion(name: "medium slice (yield after cooking)", amount: 3, gramWeight: 8), kind: .meat),
        Food(fdcId: 1098213, name: "Ground beef", emoji: "🍔", serving: "4 oz",
             portion: Portion(name: "oz, cooked", amount: 4, gramWeight: 28.35), kind: .meat),
        Food(fdcId: 1099042, name: "Tuna", emoji: "🥫", serving: "1 can",
             portion: Portion(name: "can (6.5 oz), drained", amount: 1, gramWeight: 167), kind: .seafood),
        Food(fdcId: 1103822, name: "Butter", emoji: "🧈", serving: "1 tbsp",
             portion: Portion(name: "tablespoon", amount: 1, gramWeight: 14), kind: .dairy),
        Food(fdcId: 1097512, name: "Milk", emoji: "🥛", serving: "1 cup",
             portion: Portion(name: "cup", amount: 1, gramWeight: 244), kind: .milk),
        Food(fdcId: 1102644, name: "Apple", emoji: "🍎", serving: "1 medium",
             portion: Portion(name: "medium", amount: 1, gramWeight: 200), kind: .fruit),
        Food(fdcId: 1102710, name: "Strawberries", emoji: "🍓", serving: "1 cup",
             portion: Portion(name: "cup", amount: 1, gramWeight: 150), kind: .berry),
        Food(fdcId: 1102597, name: "Orange", emoji: "🍊", serving: "1",
             portion: Portion(name: "fruit", amount: 1, gramWeight: 154), kind: .fruit),
        Food(fdcId: 1103024, name: "Potato", emoji: "🥔", serving: "1 medium",
             portion: Portion(name: "medium", amount: 1, gramWeight: 285), kind: .starchyVegetable),
        Food(fdcId: 1100374, name: "Black beans", emoji: "🫘", serving: "1 cup",
             portion: Portion(name: "cup", amount: 1, gramWeight: 185), kind: .legume),
        Food(fdcId: 172475, name: "Tofu", emoji: "🫛", serving: "½ cup",
             portion: Portion(name: "cup", amount: 0.5, gramWeight: 252), kind: .soy),
    ]
}
