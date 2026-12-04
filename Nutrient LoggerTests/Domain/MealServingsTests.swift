//
//  MealServingsTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 11/6/26.
//

import Testing

struct MealServingsTests {

    @Test func aPlainMealScalesByTheAmountLogged() {
        #expect(Meal.portionMultiplier(servingsEaten: 1, servingsMade: 1) == 1)
        #expect(Meal.portionMultiplier(servingsEaten: 0.5, servingsMade: 1) == 0.5)
    }

    @Test func aBatchDishLogsAShareOfTheBatch() {
        #expect(Meal.portionMultiplier(servingsEaten: 1, servingsMade: 4) == 0.25)
        #expect(Meal.portionMultiplier(servingsEaten: 2, servingsMade: 4) == 0.5)
    }

    @Test func neverDividesByLessThanOneServing() {
        #expect(Meal.portionMultiplier(servingsEaten: 1, servingsMade: 0) == 1)
    }

    @Test func totalGramsAddsUpEveryFoodsPortion() {
        let portions = [
            Portion(name: "slice", amount: 2, gramWeight: 40),
            Portion(name: "cup", amount: 1, gramWeight: 240),
        ]
        #expect(Meal.totalGrams(of: portions) == 320)
        #expect(Meal.totalGrams(of: []) == 0)
    }

    @Test func gramsLogAShareOfTheMealsWeight() {
        #expect(Meal.portionMultiplier(gramsEaten: 160, totalGrams: 320) == 0.5)
        #expect(Meal.portionMultiplier(gramsEaten: 640, totalGrams: 320) == 2)
        #expect(Meal.portionMultiplier(gramsEaten: 100, totalGrams: 0) == 0)
    }

    @Test func switchingUnitsKeepsTheSameAmountOfFood() {
        // A 1,200 g batch that makes 4: a serving is 300 g.
        #expect(Meal.amount(1, convertedTo: .grams, servingsMade: 4, totalGrams: 1200) == 300)
        #expect(Meal.amount(150, convertedTo: .servings, servingsMade: 4, totalGrams: 1200) == 0.5)
        // A plain 612 g meal: half of it is 306 g.
        #expect(Meal.amount(0.5, convertedTo: .grams, servingsMade: 1, totalGrams: 612) == 306)
        #expect(Meal.amount(306, convertedTo: .servings, servingsMade: 1, totalGrams: 612) == 0.5)
    }

    @Test func convertedAmountsRoundButNeverReachZero() {
        #expect(Meal.amount(1, convertedTo: .grams, servingsMade: 3, totalGrams: 1000) == 333)
        #expect(Meal.amount(250, convertedTo: .servings, servingsMade: 3, totalGrams: 1000) == 0.75)
        #expect(Meal.amount(1, convertedTo: .servings, servingsMade: 1, totalGrams: 5000) == 0.01)
        #expect(Meal.amount(0.01, convertedTo: .grams, servingsMade: 1, totalGrams: 10) == 1)
    }

    @Test func withoutKnownWeightsTheAmountIsLeftAlone() {
        #expect(Meal.amount(2, convertedTo: .grams, servingsMade: 1, totalGrams: 0) == 2)
    }

    @Test func makesTextOnlyForBatchDishes() {
        #expect(Meal.makesText(servings: 1) == nil)
        #expect(Meal.makesText(servings: 6) == "Makes 6 servings")
    }
}
