//
//  UsualsTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation
import Testing

struct UsualsTests {

    private let day = SimpleDate(year: 2026, month: 12, day: 11)!

    private func usual(_ fdcId: Int, _ name: String, _ mealTime: MealTime, grams: Double = 50) -> UsualFood {
        UsualFood(fdcId: fdcId, name: name, portion: Portion(name: "large", amount: 2, gramWeight: grams), mealTime: mealTime)
    }

    @Test func aUserSavedBeforeUsualsExistedHasNone() throws {
        let json = Data(#"{"gender":"male","mealsPerDay":2}"#.utf8)

        let decoded = try JSONDecoder().decode(User.self, from: json)

        #expect(decoded.usuals.isEmpty)
        #expect(decoded.mealsPerDay == .two)
    }

    @Test func usualsSurviveAJsonRoundTrip() throws {
        var user = User(gender: .female)
        user.usuals = [usual(1, "Eggs", .breakfast), usual(2, "Steak", .dinner, grams: 227)]

        let decoded = try JSONDecoder().decode(User.self, from: JSONEncoder().encode(user))

        #expect(decoded.usuals == user.usuals)
    }

    @Test func groupsByMealInMealOrder() {
        let usuals = [usual(2, "Steak", .dinner), usual(1, "Eggs", .breakfast), usual(3, "Butter", .dinner)]

        #expect(Usuals.mealTimes(in: usuals) == [.breakfast, .dinner])
        #expect(Usuals.foods(for: .dinner, in: usuals).map(\.name) == ["Steak", "Butter"])
        #expect(Usuals.foods(for: .lunch, in: usuals).isEmpty)
    }

    @Test func aTapAddsTheFoodThenASecondTapTakesItOut() {
        let eggs = usual(1, "Eggs", .breakfast)

        let added = Usuals.toggling(eggs, in: [])
        #expect(added == [eggs])
        #expect(Usuals.toggling(eggs, in: added).isEmpty)
    }

    @Test func theSameFoodCanBeAUsualAtTwoMeals() {
        let usuals = Usuals.toggling(usual(1, "Eggs", .dinner), in: [usual(1, "Eggs", .breakfast)])

        #expect(usuals.count == 2)
        #expect(Usuals.mealTimes(in: usuals) == [.breakfast, .dinner])
    }

    @Test func logEntriesCarryTheDateMealAndPortion() {
        let entries = Usuals.consumedFoods([usual(1, "Eggs", .breakfast), usual(2, "Steak", .dinner, grams: 227)], on: day)

        #expect(entries.map(\.dateLogged) == [day, day])
        #expect(entries.map(\.mealTime) == [.breakfast, .dinner])
        #expect(entries[1].fdcId == 2)
        #expect(entries[1].name == "Steak")
        #expect(entries[1].portion == Portion(name: "large", amount: 2, gramWeight: 227))
    }

    // MARK: - The usuals checklist

    @Test func theChecklistStartsWithEveryUsualTickedAtItsAmount() {
        let usuals = [usual(1, "Eggs", .breakfast), usual(2, "Steak", .dinner), usual(3, "Toast", .breakfast)]

        let choices = UsualChoice.all(for: .breakfast, in: usuals)

        #expect(choices.map(\.usual.name) == ["Eggs", "Toast"])
        #expect(choices.allSatisfy { $0.isIncluded && !$0.isEdited && $0.amount == 2 })
    }

    @Test func onlyTickedRowsAreLoggedAtTheAmountChosen() {
        var choices = UsualChoice.all(for: .breakfast, in: [usual(1, "Eggs", .breakfast), usual(3, "Toast", .breakfast, grams: 25)])
        choices[0].amount = 3
        choices[1].isIncluded = false

        let entries = UsualChoice.consumedFoods(choices, on: day)

        #expect(entries.count == 1)
        #expect(entries[0].name == "Eggs")
        #expect(entries[0].dateLogged == day)
        #expect(entries[0].mealTime == .breakfast)
        #expect(entries[0].portion == Portion(name: "large", amount: 3, gramWeight: 50))
    }

    @Test func editedCountsOnlyTickedRowsWithANewAmount() {
        var choices = UsualChoice.all(for: .lunch, in: [usual(1, "A", .lunch), usual(2, "B", .lunch), usual(3, "C", .lunch)])
        choices[0].amount = 1
        choices[1].amount = 4
        choices[1].isIncluded = false

        #expect(UsualChoice.editedCount(choices) == 1)
    }

    @Test func changingAnAmountKeepsTheUsualsInOrder() {
        let eggs = usual(1, "Eggs", .breakfast)
        let usuals = [eggs, usual(2, "Toast", .breakfast)]

        let changed = Usuals.settingAmount(3, of: eggs, in: usuals)

        #expect(changed.map(\.name) == ["Eggs", "Toast"])
        #expect(changed[0].portionAmount == 3)
        #expect(changed[1].portionAmount == 2)
    }

    @Test func amountChoicesIncludeTheUsualAmount() {
        let usual = UsualFood(fdcId: 1, name: "Rice", portion: Portion(name: "cup", amount: 2.5, gramWeight: 158), mealTime: .dinner)

        #expect(Usuals.amountOptions(for: usual) == [0.5, 1, 1.5, 2, 2.5, 3])
    }

    @Test func aCustomAmountJoinsTheChoices() {
        let usual = UsualFood(fdcId: 1, name: "Rice", portion: Portion(name: "cup", amount: 1, gramWeight: 158), mealTime: .dinner)

        #expect(Usuals.amountOptions(for: usual, including: 1.25) == [0.5, 1, 1.25, 1.5, 2, 3])
        #expect(Usuals.amountOptions(for: usual, including: 1) == Usuals.amountOptions(for: usual))
    }

    @Test func aCustomAmountIsSavedAndLogged() {
        let eggs = usual(1, "Eggs", .breakfast)

        let changed = Usuals.settingAmount(2.5, of: eggs, in: [eggs])
        let logged = changed[0].consumedFood(on: day)

        #expect(changed[0].portionAmount == 2.5)
        #expect(logged.portionAmount == 2.5)
        #expect(logged.portionGramWeight == 50)
        #expect(Usuals.amountOptions(for: changed[0]).contains(2.5))
    }

    @Test func aCustomAmountForThisTimeOnlyLeavesTheUsualAlone() {
        var choice = UsualChoice(usual(1, "Eggs", .breakfast))
        choice.amount = 4

        let logged = UsualChoice.consumedFoods([choice], on: day)

        #expect(logged.first?.portionAmount == 4)
        #expect(choice.usual.portionAmount == 2)
        #expect(choice.isEdited)
    }

    @Test func theCustomAmountPromptNamesTheUnit() {
        #expect(Usuals.customAmountMessage(foodName: "Eggs", portionName: "egg") == "Eggs: how many “eggs”?")
        #expect(Usuals.customAmountMessage(foodName: "Tuna", portionName: "can (6.5 oz), drained") == "Tuna: how many “cans, drained”?")
        #expect(Usuals.customAmountMessage(foodName: "Steak", portionName: "oz, cooked") == "Steak: how many “oz, cooked”?")
    }

    @Test func offersTheUsualByMealName() {
        #expect(Usuals.offerLabel(for: .breakfast) == "Log your usual breakfast")
        #expect(Usuals.offerLabel(for: .afternoonSnack) == "Log your usual afternoon snack")
    }

    @Test func repeatingTheSameFoodsAsTheUsualIsTheSameOffer() {
        let usuals = [usual(1, "Eggs", .breakfast), usual(3, "Toast", .breakfast)]
        let sameFoods = Usuals.consumedFoods(usuals.reversed(), on: day)
        let otherFoods = Usuals.consumedFoods([usual(1, "Eggs", .breakfast)], on: day)

        #expect(Usuals.isSameAsUsual(sameFoods, usualsAtMeal: usuals))
        #expect(!Usuals.isSameAsUsual(otherFoods, usualsAtMeal: usuals))
        #expect(!Usuals.isSameAsUsual([], usualsAtMeal: []))
    }

    @Test func theLogButtonCountsTheTickedFoods() {
        #expect(Usuals.logButtonTitle(count: 0) == "Pick a food")
        #expect(Usuals.logButtonTitle(count: 1) == "Log 1 food")
        #expect(Usuals.logButtonTitle(count: 4) == "Log 4 foods")
    }
}
