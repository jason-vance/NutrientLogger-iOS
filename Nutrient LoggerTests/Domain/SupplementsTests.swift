//
//  SupplementsTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import Testing

struct SupplementsTests {

    private func supplement(_ id: Int, _ name: String, isSupplement: Bool = true, isArchived: Bool = false) -> CustomFood {
        CustomFood(
            customFoodId: id,
            name: name,
            servingUnit: "capsule",
            servingGramWeight: 1,
            nutrientAmounts: ["328": 50],
            isArchived: isArchived,
            isSupplement: isSupplement
        )
    }

    private func consumed(_ mealTime: MealTime, on date: SimpleDate = .today) -> ConsumedFood {
        ConsumedFood(
            fdcId: 1,
            name: "Food",
            portionAmount: 1,
            portionGramWeight: 1,
            portionName: "capsule",
            dateLogged: date,
            mealTime: mealTime
        )
    }

    private func pair(_ amount: Double, at mealTime: MealTime) -> NutrientFoodPair {
        var nutrient = Nutrient(fdcNumber: "328", name: "Vitamin D", unitName: "mcg", amount: amount)
        nutrient.mealTime = mealTime
        var food = FoodItem(fdcId: 1)
        food.mealTime = mealTime
        return NutrientFoodPair(nutrient: nutrient, food: food)
    }

    // MARK: - Meal rules

    @Test func supplementsAreNotAMeal() {
        #expect(!MealTime.supplements.isMeal)
        #expect(MealTime.validFields.allSatisfy { $0.isMeal })
        #expect(!MealTime.validFields.contains(.supplements))
    }

    @Test func supplementsNeverMakeAFullDay() {
        #expect(!FullLoggingDay.isComplete(mealTimes: [.supplements], mealsPerDay: .one))
        #expect(!FullLoggingDay.isComplete(mealTimes: [.breakfast, .supplements], mealsPerDay: .two))
        #expect(!FullLoggingDay.isComplete(mealTimes: [.breakfast, .lunch, .supplements], mealsPerDay: .threeOrMore))
        #expect(FullLoggingDay.isComplete(mealTimes: [.breakfast, .lunch, .dinner, .supplements], mealsPerDay: .threeOrMore))
        #expect(FullLoggingDay.isComplete(mealTimes: [.lunch, .supplements], mealsPerDay: .one))
    }

    @Test func aDayOfOnlySupplementsStillAsksForMeals() {
        let message = FirstDayReminder.message(
            mealTimesLogged: [.supplements],
            hasLoggedBefore: false,
            diet: nil,
            mealsPerDay: .threeOrMore
        )
        #expect(message.title == "What did you eat today?")
    }

    @Test func supplementsSortAfterTheMeals() {
        #expect(MealTime.eveningSnack < .supplements)
        #expect(MealTime.supplements < .none)
    }

    // MARK: - The Supplements card

    @Test func foodsWithNoMealTimeGetTheirOwnCard() {
        let meals = DashboardMealList.from([consumed(.none), consumed(.none)])
        #expect(meals.last?.mealTime == MealTime.none)
        #expect(meals.last?.foods.count == 2)
    }

    @Test func theSupplementsCardShowsOnlyWhenSomethingIsThereOrTheUserTakesThem() {
        let plain = DashboardMealList.from([consumed(.breakfast)])
        #expect(!plain.contains { $0.mealTime == .supplements })

        let logged = DashboardMealList.from([consumed(.supplements)])
        #expect(logged.last?.mealTime == .supplements)
        #expect(logged.last?.foods.count == 1)

        let offered = DashboardMealList.from([], includesSupplements: true)
        #expect(offered.last?.mealTime == .supplements)
        #expect(offered.last?.foods.isEmpty == true)
    }

    // MARK: - The stack

    @Test func theStackKeepsItsOrderAndSkipsWhatIsGone() {
        let foods = [
            supplement(-1, "Vitamin D"),
            supplement(-2, "Magnesium"),
            supplement(-3, "Old fish oil", isArchived: true),
            supplement(-4, "Granola", isSupplement: false),
        ]
        let stack = [
            SupplementDose(customFoodId: -2, doses: 2),
            SupplementDose(customFoodId: -3, doses: 1),
            SupplementDose(customFoodId: -1, doses: 1),
            SupplementDose(customFoodId: -4, doses: 1),
            SupplementDose(customFoodId: -9, doses: 1),
        ]
        let items = Supplements.items(in: stack, foods: foods)
        #expect(items.map(\.food.name) == ["Magnesium", "Vitamin D"])
        #expect(items.first?.dose.doses == 2)
    }

    @Test func otherSupplementsAreTheOnesNotInTheStackByName() {
        let foods = [supplement(-1, "Zinc"), supplement(-2, "Iron"), supplement(-3, "B12"), supplement(-4, "Bread", isSupplement: false)]
        let others = Supplements.others(in: [SupplementDose(customFoodId: -2, doses: 1)], foods: foods)
        #expect(others.map(\.name) == ["B12", "Zinc"])
    }

    @Test func addingRemovingAndChangingADose() {
        var stack = Supplements.adding(-1, to: [])
        stack = Supplements.adding(-2, to: stack)
        stack = Supplements.adding(-1, to: stack)
        #expect(stack.map(\.customFoodId) == [-1, -2])
        #expect(stack.allSatisfy { $0.doses == 1 })

        stack = Supplements.setting(doses: 2, for: -1, in: stack)
        #expect(stack == [SupplementDose(customFoodId: -1, doses: 2), SupplementDose(customFoodId: -2, doses: 1)])

        stack = Supplements.removing(-1, from: stack)
        #expect(stack.map(\.customFoodId) == [-2])
    }

    @Test func doseTextIsPluralForMoreThanOne() {
        #expect(Supplements.doseText(1, unit: "capsule") == "1 capsule")
        #expect(Supplements.doseText(2, unit: "capsule") == "2 capsules")
        #expect(Supplements.doseText(0.5, unit: "tablet") == "½ tablet")
        #expect(Supplements.doseText(3, unit: "gummy") == "3 gummies")
        #expect(Supplements.doseText(2, unit: "packet") == "2 packets")
        #expect(Supplements.doseText(2, unit: "ml") == "2 ml")
    }

    @Test func doseOptionsIncludeTheCurrentDose() {
        #expect(Supplements.doseOptions(including: 5) == [0.5, 1, 1.5, 2, 3, 4, 5])
        #expect(Supplements.doseOptions(including: 2) == Supplements.doseOptions)
    }

    @Test func logButtonTitleCountsSupplements() {
        #expect(Supplements.logButtonTitle(count: 0) == "Pick a supplement")
        #expect(Supplements.logButtonTitle(count: 1) == "Log 1 supplement")
        #expect(Supplements.logButtonTitle(count: 3) == "Log 3 supplements")
    }

    // MARK: - Food and supplements

    @Test func theSplitSeparatesSupplementsFromFood() {
        let split = SupplementSplit([pair(3, at: .breakfast), pair(2.7, at: .dinner), pair(15, at: .supplements)])
        #expect(abs(split.fromFood - 5.7) < 0.0001)
        #expect(split.fromSupplements == 15)
        // The day's total still counts both.
        #expect(abs(split.fromFood + split.fromSupplements - 20.7) < 0.0001)
    }

    @Test func theSplitReadsAsSharesOfTheGoal() {
        let split = SupplementSplit(fromFood: 5.7, fromSupplements: 15)
        #expect(split.text(goal: 15, unit: "mcg") == "38% of your goal from food, 100% from supplements")
        #expect(split.text(goal: nil, unit: "mcg") == "5.7 mcg from food, 15 mcg from supplements")
    }

    @Test func noSplitWithoutSupplements() {
        let split = SupplementSplit([pair(3, at: .breakfast)])
        #expect(!split.hasSupplements)
        #expect(split.text(goal: 15, unit: "mcg") == nil)
    }

    // MARK: - Saved data

    @Test func customFoodsSavedBeforeSupplementsStillLoad() throws {
        let json = #"[{"customFoodId":-1,"created":0,"name":"Granola","servingUnit":"cup","servingGramWeight":60,"nutrientAmounts":{"208":250},"barcode":"0123"}]"#
        let foods = try JSONDecoder().decode([CustomFood].self, from: Data(json.utf8))
        #expect(foods.first?.isSupplement == false)
        #expect(foods.first?.isArchived == false)
        #expect(foods.first?.barcode == "0123")
    }

    @Test func aSupplementRoundTrips() throws {
        let food = supplement(-5, "Vitamin D")
        let decoded = try JSONDecoder().decode(CustomFood.self, from: JSONEncoder().encode(food))
        #expect(decoded.isSupplement)
        #expect(decoded == food)
    }

    @Test func profilesSavedBeforeTheStackStillLoad() throws {
        let json = #"{"gender":"male","mealsPerDay":3}"#
        let user = try JSONDecoder().decode(User.self, from: Data(json.utf8))
        #expect(user.supplementStack.isEmpty)
    }

    @Test func theStackRoundTripsWithTheProfile() throws {
        var user = User()
        user.supplementStack = [SupplementDose(customFoodId: -1, doses: 2)]
        let decoded = try JSONDecoder().decode(User.self, from: JSONEncoder().encode(user))
        #expect(decoded.supplementStack == user.supplementStack)
    }

    @Test func savingACopyKeepsTheLatestLists() {
        var stale = User()
        stale.calorieGoal = 1800
        var latest = User()
        latest.supplementStack = [SupplementDose(customFoodId: -1, doses: 1)]
        latest.usuals = [UsualFood(fdcId: 1, name: "Egg", portion: Portion(name: "large", amount: 2, gramWeight: 50), mealTime: .breakfast)]

        let saved = stale.keepingLists(from: latest)
        #expect(saved.calorieGoal == 1800)
        #expect(saved.supplementStack == latest.supplementStack)
        #expect(saved.usuals == latest.usuals)
    }
}
