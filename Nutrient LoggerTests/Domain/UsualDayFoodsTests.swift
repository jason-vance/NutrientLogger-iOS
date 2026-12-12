//
//  UsualDayFoodsTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/11/26.
//

import Testing

struct UsualDayFoodsTests {

    private let animalKinds: Set<GapFoods.Kind> = [.meat, .organ, .seafood, .egg, .dairy, .milk]

    @Test func aBalancedEaterSeesTheEverydayFoods() {
        let names = UsualDayFoods.grid(for: .balanced).map(\.name)
        #expect(names.count == UsualDayFoods.maxShown)
        #expect(Array(names.prefix(4)) == ["Eggs", "Steak", "Chicken", "Salmon"])
        #expect(names.contains("Toast"))
        #expect(names.contains("Pasta"))
        #expect(!names.contains("Bacon"))
    }

    @Test func aCarnivoreSeesOnlyAnimalFoods() {
        let grid = UsualDayFoods.grid(for: .carnivore)
        #expect(grid.allSatisfy { animalKinds.contains($0.kind) })
        #expect(grid.map(\.name).contains("Bacon"))
        #expect(grid.count >= 10)
    }

    @Test func aPlantBasedEaterSeesNoAnimalFoods() {
        let grid = UsualDayFoods.grid(for: .plantBased)
        #expect(grid.allSatisfy { !animalKinds.contains($0.kind) })
        #expect(grid.map(\.name).contains("Tofu"))
    }

    @Test func ketoLeavesOutGrainsAndFruit() {
        let kinds = Set(UsualDayFoods.grid(for: .ketoLowCarb).map(\.kind))
        #expect(!kinds.contains(.grain))
        #expect(!kinds.contains(.fruit))
        #expect(!kinds.contains(.milk))
    }

    @Test func noDietLeavesTheGridNearlyEmpty() {
        for diet in NutritionDietPreset.allCases {
            let count = UsualDayFoods.grid(for: diet).count
            #expect(count >= 10, "\(diet) shows \(count)")
            #expect(count <= UsualDayFoods.maxShown)
        }
    }

    @Test func noDietChosenMeansBalanced() {
        #expect(UsualDayFoods.grid(for: nil) == UsualDayFoods.grid(for: .balanced))
    }

    @Test func everyFoodIsListedOnce() {
        let ids = UsualDayFoods.all.map(\.fdcId)
        #expect(Set(ids).count == ids.count)
    }

    @Test func thePickerStartsOnTheMealMostLikelyEaten() {
        #expect(UsualDayFoods.startingMeal(for: .threeOrMore) == .breakfast)
        #expect(UsualDayFoods.startingMeal(for: .two) == .lunch)
        #expect(UsualDayFoods.startingMeal(for: .one) == .dinner)
    }

    @Test func snacksAreSavedAsTheAfternoonSnack() {
        #expect(UsualDayFoods.meals == [.breakfast, .lunch, .dinner, .afternoonSnack])
        #expect(UsualDayFoods.label(for: .afternoonSnack) == "Snacks")
        #expect(UsualDayFoods.label(for: .breakfast) == "Breakfast")
    }

    @Test func aPickBecomesAUsualAtThatMealWithTheTilesPortion() {
        let eggs = UsualDayFoods.all[0]
        let usual = UsualDayFoods.usualFood(eggs, at: .breakfast)
        #expect(usual.fdcId == eggs.fdcId)
        #expect(usual.name == "Eggs")
        #expect(usual.mealTime == .breakfast)
        #expect(usual.portion == Portion(name: "egg", amount: 3, gramWeight: 55))
    }

    @Test func tappingTheSameTileAtTwoMealsKeepsBoth() {
        let banana = UsualDayFoods.all.first { $0.name == "Banana" }!
        var picks: [UsualFood] = []
        picks = Usuals.toggling(UsualDayFoods.usualFood(banana, at: .breakfast), in: picks)
        picks = Usuals.toggling(UsualDayFoods.usualFood(banana, at: .afternoonSnack), in: picks)
        #expect(picks.map(\.mealTime) == [.breakfast, .afternoonSnack])

        picks = Usuals.toggling(UsualDayFoods.usualFood(banana, at: .breakfast), in: picks)
        #expect(picks.map(\.mealTime) == [.afternoonSnack])
    }

    @Test func theCountSaysHowManyMoreAreNeeded() {
        #expect(UsualDayFoods.pickCountText(0) == "Pick at least 3 foods (0 so far)")
        #expect(UsualDayFoods.pickCountText(2) == "Pick at least 3 foods (2 so far)")
        #expect(UsualDayFoods.pickCountText(3) == "3 foods picked")
        #expect(UsualDayFoods.pickCountText(7) == "7 foods picked")
    }
}
