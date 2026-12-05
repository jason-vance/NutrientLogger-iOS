//
//  MealDuplicateTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/4/26.
//

import Testing

struct MealDuplicateTests {

    // MARK: - Naming the copy

    @Test func aCopyIsNamedAfterTheOriginal() {
        #expect(Meal.copyName(for: "Chili", existingNames: ["Chili"]) == "Chili copy")
    }

    @Test func aSecondCopyIsNumbered() {
        #expect(Meal.copyName(for: "Chili", existingNames: ["Chili", "Chili copy"]) == "Chili copy 2")
        #expect(Meal.copyName(for: "Chili", existingNames: ["Chili", "Chili copy", "Chili copy 2"]) == "Chili copy 3")
    }

    @Test func aFreedNumberIsNotSkipped() {
        // "Chili copy" was renamed or deleted, so the plain name is free again.
        #expect(Meal.copyName(for: "Chili", existingNames: ["Chili", "Chili copy 2"]) == "Chili copy")
    }

    @Test func takenNamesMatchWhateverTheirCase() {
        #expect(Meal.copyName(for: "Chili", existingNames: ["chili COPY"]) == "Chili copy 2")
    }

    @Test func spaceAroundTheNameIsDropped() {
        #expect(Meal.copyName(for: "  Chili \n", existingNames: []) == "Chili copy")
    }

    @Test func aMealWithoutANameStillGetsOne() {
        #expect(Meal.copyName(for: "  ", existingNames: []) == "Copy")
        #expect(Meal.copyName(for: "", existingNames: ["Copy"]) == "Copy 2")
    }

    @Test func aCopyOfACopyKeepsGoing() {
        #expect(Meal.copyName(for: "Chili copy", existingNames: ["Chili", "Chili copy"]) == "Chili copy copy")
    }

    // MARK: - What the copy holds

    private let beans = Meal.FoodWithPortion(
        foodFdcId: 173735, foodName: "Beans, kidney, canned", portionAmount: 2, portionGramWeight: 256, portionName: "cup"
    )
    private let beef = Meal.FoodWithPortion(
        foodFdcId: 174032, foodName: "Beef, ground, 85% lean", portionAmount: 16, portionGramWeight: 28.35, portionName: "oz"
    )

    @Test func theCopyHasTheSameFoodsAndServings() {
        let duplicate = Meal.Duplicate(name: "Chili", servings: 6, foods: [beans, beef], existingNames: ["Chili"])

        #expect(duplicate.name == "Chili copy")
        #expect(duplicate.servings == 6)
        #expect(duplicate.foods.map(\.foodFdcId) == [173735, 174032])
        #expect(duplicate.foods.map(\.foodName) == ["Beans, kidney, canned", "Beef, ground, 85% lean"])
        #expect(duplicate.foods.map(\.portionAmount) == [2, 16])
        #expect(duplicate.foods.map(\.portionGramWeight) == [256, 28.35])
        #expect(duplicate.foods.map(\.portionName) == ["cup", "oz"])
    }

    @Test func theCopysFoodsAreNewOnes() {
        let duplicate = Meal.Duplicate(name: "Chili", servings: 6, foods: [beans, beef], existingNames: [])

        let foods = duplicate.makeFoods()

        #expect(foods.count == 2)
        #expect(foods[0] !== beans)
        #expect(foods[1] !== beef)
        #expect(foods[0].foodFdcId == beans.foodFdcId)
        #expect(foods[0].foodName == beans.foodName)
        #expect(foods[0].portionAmount == beans.portionAmount)
        #expect(foods[0].portionGramWeight == beans.portionGramWeight)
        #expect(foods[0].portionName == beans.portionName)
        #expect(foods[1].foodFdcId == beef.foodFdcId)
    }

    @Test func aMealWithNoFoodsCanStillBeCopied() {
        let duplicate = Meal.Duplicate(name: "Snack plate", servings: 1, foods: [], existingNames: [])

        #expect(duplicate.foods.isEmpty)
        #expect(duplicate.makeFoods().isEmpty)
    }
}
