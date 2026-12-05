//
//  FullLoggingDayTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 6/14/26.
//

import Foundation
import Testing

struct FullLoggingDayTests {

    let today = SimpleDate(rawValue: 20260614)!
    let yesterday = SimpleDate(rawValue: 20260613)!

    private func food(mealTime: MealTime, dateLogged: SimpleDate) -> ConsumedFood {
        ConsumedFood(
            fdcId: 1,
            name: "Test Food",
            portionAmount: 1,
            portionGramWeight: 100,
            portionName: "serving",
            dateLogged: dateLogged,
            mealTime: mealTime
        )
    }

    @Test func testIsCompleteWhenBreakfastLunchAndDinnerAreAllLogged() throws {
        let foods = [
            food(mealTime: .breakfast, dateLogged: today),
            food(mealTime: .lunch, dateLogged: today),
            food(mealTime: .dinner, dateLogged: today),
        ]

        #expect(FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .threeOrMore))
    }

    @Test func testIsNotCompleteWhenAMealTimeIsMissing() throws {
        let foods = [
            food(mealTime: .breakfast, dateLogged: today),
            food(mealTime: .lunch, dateLogged: today),
        ]

        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .threeOrMore))
    }

    @Test func testSnacksDoNotCountTowardCompletion() throws {
        let foods = [
            food(mealTime: .breakfast, dateLogged: today),
            food(mealTime: .lunch, dateLogged: today),
            food(mealTime: .morningSnack, dateLogged: today),
            food(mealTime: .afternoonSnack, dateLogged: today),
            food(mealTime: .eveningSnack, dateLogged: today),
        ]

        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .threeOrMore))
    }

    @Test func testOnlyCountsFoodsLoggedOnTheGivenDate() throws {
        let foods = [
            food(mealTime: .breakfast, dateLogged: today),
            food(mealTime: .lunch, dateLogged: today),
            food(mealTime: .dinner, dateLogged: yesterday),
        ]

        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .threeOrMore))
    }

    @Test func testEmptyFoodsIsNotComplete() throws {
        for mealsPerDay in MealsPerDay.allCases {
            #expect(!FullLoggingDay.isComplete([], on: today, mealsPerDay: mealsPerDay))
        }
    }

    // MARK: - One and two meals a day

    @Test func testOneMealADayIsCompleteAfterAnyMeal() throws {
        #expect(FullLoggingDay.isComplete([food(mealTime: .dinner, dateLogged: today)], on: today, mealsPerDay: .one))
    }

    @Test func testOneMealADayCountsAMealFiledUnderASnack() throws {
        // A 3 pm meal is filed under Afternoon Snack unless the user changes it.
        let foods = [food(mealTime: .afternoonSnack, dateLogged: today)]

        #expect(FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .one))
        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .two))
    }

    @Test func testTwoMealsADayNeedsTwoMealTimes() throws {
        let foods = [
            food(mealTime: .lunch, dateLogged: today),
            food(mealTime: .dinner, dateLogged: today),
        ]

        #expect(FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .two))
        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .threeOrMore))
    }

    @Test func testTwoFoodsInOneMealTimeAreOneMeal() throws {
        let foods = [
            food(mealTime: .dinner, dateLogged: today),
            food(mealTime: .dinner, dateLogged: today),
        ]

        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .two))
    }

    @Test func testTwoMealsADayIgnoresOtherDays() throws {
        let foods = [
            food(mealTime: .lunch, dateLogged: today),
            food(mealTime: .dinner, dateLogged: yesterday),
        ]

        #expect(!FullLoggingDay.isComplete(foods, on: today, mealsPerDay: .two))
    }

    @Test func testMealTimesAloneDecideCompletion() throws {
        #expect(FullLoggingDay.isComplete(mealTimes: [.none], mealsPerDay: .one))
        #expect(FullLoggingDay.isComplete(mealTimes: [.breakfast, .eveningSnack], mealsPerDay: .two))
        #expect(!FullLoggingDay.isComplete(mealTimes: [.breakfast, .eveningSnack], mealsPerDay: .threeOrMore))
        #expect(FullLoggingDay.isComplete(mealTimes: [.breakfast, .lunch, .dinner, .morningSnack], mealsPerDay: .threeOrMore))
    }
}

struct MealsPerDayTests {

    @Test func threeMealsIsTheDefault() {
        #expect(MealsPerDay.default == .threeOrMore)
        #expect(User().mealsPerDay == .threeOrMore)
    }

    @Test func rawValuesAreTheMealCounts() {
        #expect(MealsPerDay.allCases.map(\.rawValue) == [1, 2, 3])
        #expect(MealsPerDay.allCases.map(\.label) == ["1", "2", "3 or more"])
        #expect(MealsPerDay.allCases.map(\.readBack) == ["1 meal", "2 meals", "3+ meals"])
    }

    @Test func aUserSavedBeforeTheQuestionExistedEatsThreeMeals() throws {
        let saved = Data(#"{"gender":"male","micronutrientGoals":{}}"#.utf8)

        let user = try JSONDecoder().decode(User.self, from: saved)

        #expect(user.mealsPerDay == .threeOrMore)
    }

    @Test func theAnswerSurvivesSavingAndLoading() throws {
        var user = User.sample
        user.mealsPerDay = .one

        let loaded = try JSONDecoder().decode(User.self, from: JSONEncoder().encode(user))

        #expect(loaded.mealsPerDay == .one)
        #expect(loaded == user)
    }
}

struct DoneForTodayTests {

    private func isOffered(
        isViewingToday: Bool = true,
        hasLoggedFoodToday: Bool = true,
        isFullLoggingDay: Bool = false,
        hasShownFirstDayRecap: Bool = false
    ) -> Bool {
        DoneForToday.isOffered(
            isViewingToday: isViewingToday,
            hasLoggedFoodToday: hasLoggedFoodToday,
            isFullLoggingDay: isFullLoggingDay,
            hasShownFirstDayRecap: hasShownFirstDayRecap
        )
    }

    @Test func offeredOnceSomethingIsLoggedToday() {
        #expect(isOffered())
    }

    @Test func notOfferedBeforeAnythingIsLogged() {
        #expect(!isOffered(hasLoggedFoodToday: false))
    }

    @Test func notOfferedOnceTheRecapHasBeenShown() {
        #expect(!isOffered(hasShownFirstDayRecap: true))
    }

    @Test func notOfferedOnAFullDayWhoseRecapOpensByItself() {
        #expect(!isOffered(isFullLoggingDay: true))
    }

    @Test func notOfferedWhileLookingAtAnotherDay() {
        #expect(!isOffered(isViewingToday: false))
    }

    @Test func aDayIsDoneOnlyOnTheDateTheUserSaidSo() {
        let today = SimpleDate(year: 2026, month: 12, day: 4)!
        let yesterday = today.adding(days: -1)

        #expect(DoneForToday.isDone(today, doneDateRaw: Int(today)))
        #expect(!DoneForToday.isDone(today, doneDateRaw: Int(yesterday)))
        #expect(!DoneForToday.isDone(today, doneDateRaw: 0))
    }

    @Test func completionIsNamedAsAnalyticsExpectsIt() {
        #expect(FirstFullDayCompletion.meals.rawValue == "meals")
        #expect(FirstFullDayCompletion.doneButton.rawValue == "done_button")
    }
}

struct FirstFullDayTests {

    private let friday = SimpleDate(year: 2026, month: 11, day: 6)!

    private func food(_ date: SimpleDate, _ mealTime: MealTime) -> ConsumedFood {
        ConsumedFood(fdcId: 1, name: "Eggs", portionAmount: 1, portionGramWeight: 50, portionName: "large",
                     dateLogged: date, mealTime: mealTime)
    }

    @Test func findsAnEarlierFullDay() {
        let thursday = friday.adding(days: -1)
        let full = [food(thursday, .breakfast), food(thursday, .lunch), food(thursday, .dinner)]
        #expect(FullLoggingDay.hasEarlierFullDay(full, before: friday, mealsPerDay: .threeOrMore))
        #expect(!FullLoggingDay.hasEarlierFullDay(full, before: thursday, mealsPerDay: .threeOrMore))
        #expect(!FullLoggingDay.hasEarlierFullDay(Array(full.prefix(2)), before: friday, mealsPerDay: .threeOrMore))
    }

    @Test func anEarlierDayIsFullByTheUsersOwnMealCount() {
        let thursday = friday.adding(days: -1)
        let oneMeal = [food(thursday, .dinner)]
        #expect(FullLoggingDay.hasEarlierFullDay(oneMeal, before: friday, mealsPerDay: .one))
        #expect(!FullLoggingDay.hasEarlierFullDay(oneMeal, before: friday, mealsPerDay: .two))
        #expect(!FullLoggingDay.hasEarlierFullDay(oneMeal, before: thursday, mealsPerDay: .one))

        // One meal on each of two days is never a two-meal day.
        let wednesday = friday.adding(days: -2)
        let spread = [food(wednesday, .lunch), food(thursday, .dinner)]
        #expect(!FullLoggingDay.hasEarlierFullDay(spread, before: friday, mealsPerDay: .two))
    }

    @Test func timesFromOnboardingStart() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Denver")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 11, day: 6, hour: 8))!
        let sameEvening = calendar.date(from: DateComponents(year: 2026, month: 11, day: 6, hour: 20, minute: 30))!
        let nextDay = calendar.date(from: DateComponents(year: 2026, month: 11, day: 7, hour: 9))!

        #expect(FirstFullDayTiming.minutes(onboardingStartedAt: start.timeIntervalSince1970, now: sameEvening) == 750)
        #expect(FirstFullDayTiming.dayNumber(onboardingStartedAt: start.timeIntervalSince1970, now: sameEvening, calendar: calendar) == 1)
        #expect(FirstFullDayTiming.dayNumber(onboardingStartedAt: start.timeIntervalSince1970, now: nextDay, calendar: calendar) == 2)
        #expect(FirstFullDayTiming.minutes(onboardingStartedAt: 0, now: nextDay) == nil)
    }
}
