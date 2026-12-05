//
//  Meal.swift
//  Meal
//
//  Created by Jason Vance on 8/22/21.
//

import Foundation
import SwiftData

@Model
class Meal: Identifiable {
    
    var created: Date = Date.now
    var name: String
    /// How many servings the foods make together. 1 for a meal; more for a dish cooked in a batch,
    /// like a pot of chili that makes 6. Logging then goes by servings, not the whole batch.
    var servings: Double = 1
    
    @Relationship(deleteRule: .cascade)
    var foodsWithPortions: [FoodWithPortion] = []
    
    public init(name: String) {
        self.name = name
    }
    
    /// How much of each food to log for `servingsEaten` of a dish that makes `servingsMade`.
    static func portionMultiplier(servingsEaten: Double, servingsMade: Double) -> Double {
        servingsEaten / max(servingsMade, 1)
    }

    /// The weight of all the foods together, in grams: the whole batch for a batch dish.
    static func totalGrams(of portions: [Portion]) -> Double {
        portions.reduce(0) { $0 + $1.amount * $1.gramWeight }
    }

    /// How much of each food to log for `gramsEaten` of a meal whose foods weigh `totalGrams` together.
    static func portionMultiplier(gramsEaten: Double, totalGrams: Double) -> Double {
        totalGrams > 0 ? gramsEaten / totalGrams : 0
    }

    /// The same amount of food in the other unit, so switching between them doesn't change what's
    /// logged: 1 serving of a 1,200 g dish that makes 4 is 300 g, and 150 g of it is 0.5 servings.
    /// Grams round to whole grams and servings to two decimals, never down to zero.
    static func amount(_ amount: Double, convertedTo unit: MealLogUnit, servingsMade: Double, totalGrams: Double) -> Double {
        guard totalGrams > 0 else { return amount }
        let servings = max(servingsMade, 1)
        switch unit {
        case .grams:
            return max((amount / servings * totalGrams).rounded(), 1)
        case .servings:
            return max((amount / totalGrams * servings * 100).rounded() / 100, 0.01)
        }
    }

    /// One-tap amounts when logging by weight.
    static let gramQuickAmounts: [Double] = [100, 200, 300, 400]

    /// "Makes 6 servings", or nil for a plain meal.
    static func makesText(servings: Double) -> String? {
        guard servings > 1 else { return nil }
        return "Makes \(servings.formatted(maxDigits: 2)) servings"
    }

    public var foodCount: Int {
        get { foodsWithPortions.count }
    }

    public func equalNameAndFoodCount(_ other: Meal) -> Bool {
        return name == other.name
            && foodCount == other.foodCount
    }

    public var anyFoods: Bool {
        get { !foodsWithPortions.isEmpty }
    }

    public func addFood(_ foodWithPortion: FoodWithPortion) {
        addFoods([ foodWithPortion ])
    }

    public func addFoods(_ foods: [FoodWithPortion]) {
        self.foodsWithPortions.append(contentsOf: foods)
    }

    @Model
    class FoodWithPortion: Equatable {
        
        public var created: Date = Date.now
        
        @Relationship(inverse: \Meal.foodsWithPortions)
        public var meal: Meal?
        
        public var foodFdcId: Int
        public var foodName: String
        public var portionAmount: Double
        public var portionGramWeight: Double
        public var portionName: String
        
        public init(foodFdcId: Int) {
            self.foodFdcId = foodFdcId
            foodName = ""
            portionAmount = 0
            portionGramWeight = 0
            portionName = ""
        }
        
        public init(foodFdcId: Int, foodName: String, portionAmount: Double, portionGramWeight: Double, portionName: String) {
            self.foodFdcId = foodFdcId
            self.foodName = foodName
            self.portionAmount = portionAmount
            self.portionGramWeight = portionGramWeight
            self.portionName = portionName
        }
        
        init(food: FoodItem, portion: Portion) {
            self.foodFdcId = food.fdcId
            self.foodName = food.name
            self.portionAmount = portion.amount
            self.portionGramWeight = portion.gramWeight
            self.portionName = portion.name
        }
    }
    
    func matchesAll(of tokens: [any StringProtocol]) -> Bool {
        let searchableText = ([name] + foodsWithPortions.map(\.foodName))
            .joined(separator: " ")
        return searchableText.caseInsensitiveContainsAll(of: tokens)
    }
}

extension Meal: Equatable { }

extension Meal.FoodWithPortion {
    var portion: Portion {
        Portion(name: portionName, amount: portionAmount, gramWeight: portionGramWeight)
    }
}

extension Meal {

    /// What a duplicate of a saved meal starts with: the same foods and servings under a new name.
    /// It opens in the editor, and nothing is saved until the user saves it there.
    struct Duplicate: Hashable {

        struct Food: Hashable {
            let foodFdcId: Int
            let foodName: String
            let portionAmount: Double
            let portionGramWeight: Double
            let portionName: String
        }

        let name: String
        let servings: Double
        let foods: [Food]

        /// - Parameter existingNames: The names of the meals already saved, so the copy gets one
        ///   that isn't taken.
        init(name: String, servings: Double, foods: [Meal.FoodWithPortion], existingNames: [String]) {
            self.name = Meal.copyName(for: name, existingNames: existingNames)
            self.servings = servings
            self.foods = foods.map {
                Food(
                    foodFdcId: $0.foodFdcId,
                    foodName: $0.foodName,
                    portionAmount: $0.portionAmount,
                    portionGramWeight: $0.portionGramWeight,
                    portionName: $0.portionName
                )
            }
        }

        /// New foods for the copy. The original's foods belong to the original.
        func makeFoods() -> [Meal.FoodWithPortion] {
            foods.map {
                Meal.FoodWithPortion(
                    foodFdcId: $0.foodFdcId,
                    foodName: $0.foodName,
                    portionAmount: $0.portionAmount,
                    portionGramWeight: $0.portionGramWeight,
                    portionName: $0.portionName
                )
            }
        }
    }

    /// The name a duplicate starts with: "Chili copy", or "Chili copy 2" when a meal already has
    /// that name.
    static func copyName(for name: String, existingNames: [String]) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "Copy" : "\(trimmed) copy"
        let taken = Set(existingNames.map { $0.lowercased() })
        guard taken.contains(base.lowercased()) else { return base }

        var number = 2
        while taken.contains("\(base) \(number)".lowercased()) { number += 1 }
        return "\(base) \(number)"
    }
}

/// How a saved meal is logged: by the serving (or a share of a plain meal), or by weight, for
/// someone who puts their bowl on a scale.
enum MealLogUnit: Hashable {
    case servings, grams
}

extension Meal {
    static var sample: Meal {
        let meal = Meal(name: "Sample Meal")
        meal.addFoods(FoodItem.sampleFoods.prefix(3).map { food in
            let portion = Portion(name: food.portionName, amount: food.amount, gramWeight: food.gramWeight)
            return FoodWithPortion(food: food, portion: portion)
        })
        return meal
    }
}
