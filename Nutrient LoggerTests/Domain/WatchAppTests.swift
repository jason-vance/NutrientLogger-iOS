//
//  WatchAppTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import Testing

// MARK: - The day the phone sends

struct WatchAppDayTests {

    static let today: SimpleDate = 20261212

    static func sampleDay() -> WatchAppDay {
        WatchAppDay(
            day: today,
            calories: .init(amount: 1200, goal: 2000),
            carbs: .init(amount: 150, goal: 250),
            fat: .init(amount: 40, goal: 67),
            protein: .init(amount: 60, goal: 100),
            water: .init(
                grams: 474,
                goalGrams: 2750,
                unit: "cups",
                quickAmounts: [.init(label: "1 cup", grams: 237), .init(label: "1.5 cups", grams: 355.5)]
            ),
            vitamins: [
                .init(id: "328", name: "Vitamin D", amount: 3, unit: "μg", target: 15, isDietGap: true),
                .init(id: "401", name: "Vitamin C", amount: 95, unit: "mg", target: 90, isDietGap: false),
            ],
            minerals: [
                .init(id: "304", name: "Magnesium", amount: 248, unit: "mg", target: 400, isDietGap: false),
            ],
            gapIds: ["328", "304"],
            usualMeals: [
                .init(mealTime: "Breakfast", foodNames: ["Eggs", "Toast"], calories: 420, isLoggedToday: true),
                .init(mealTime: "Lunch", foodNames: ["Salad"], calories: 350, isLoggedToday: false),
            ]
        )
    }

    @Test func aDayRoundTripsThroughAWatchConnectivityDictionary() {
        let day = Self.sampleDay()
        #expect(WatchAppDay.from(day.dictionary()) == day)
    }

    @Test func aDictionaryWithoutADayReadsAsNone() {
        #expect(WatchAppDay.from([:]) == nil)
        #expect(WatchAppDay.from([WatchAppDay.transferKey: Data("nonsense".utf8)]) == nil)
    }

    @Test func gapsComeInTheOrderGiven() {
        #expect(Self.sampleDay().gaps.map(\.name) == ["Vitamin D", "Magnesium"])
    }

    @Test func nutrientChoicesListTheDietsGapsFirst() {
        #expect(Self.sampleDay().nutrientChoices.map(\.id) == ["328", "401", "304"])
    }

    @Test func aNutrientReadsAsAPercentAndAnAmount() {
        let magnesium = Self.sampleDay().nutrient(withId: "304")!
        #expect(magnesium.percentText == "62%")
        #expect(magnesium.amountText == "248 of 400 mg")
        let noTarget = WatchAppDay.Nutrient(id: "1", name: "X", amount: 2.5, unit: "mg", target: 0, isDietGap: false)
        #expect(noTarget.percentText == "–")
        #expect(noTarget.amountText == "2.5 mg")
    }

    @Test func onItsOwnDayTheDayIsUnchanged() {
        let day = Self.sampleDay()
        #expect(day.showing(Self.today) == day)
    }

    @Test func onTheNextDayEveryAmountIsZeroButTheGoalsStay() {
        let next = Self.sampleDay().showing(20261213)

        #expect(next.day == 20261213)
        #expect(next.calories == .init(amount: 0, goal: 2000))
        #expect(next.protein.amount == 0)
        #expect(next.water.grams == 0)
        #expect(next.water.goalGrams == 2750)
        #expect(next.water.quickAmounts.count == 2)
        #expect(next.nutrients.allSatisfy { $0.amount == 0 })
        #expect(next.nutrient(withId: "304")?.target == 400)
        #expect(next.gapIds.isEmpty)
        #expect(next.usualMeals.allSatisfy { !$0.isLoggedToday })
        #expect(next.usualMeals.count == 2)
    }

    @Test func loggingWaterShowsRightAway() {
        let request = WatchAppRequest(day: Self.today, action: .logWater(grams: 237))
        #expect(Self.sampleDay().applying(request).water.grams == 711)
    }

    @Test func loggingAUsualMealAddsItsCaloriesAndMarksItLogged() {
        let request = WatchAppRequest(day: Self.today, action: .logUsualMeal(mealTime: "Lunch"))
        let day = Self.sampleDay().applying(request)

        #expect(day.calories.amount == 1550)
        #expect(day.usualMeals.first { $0.mealTime == "Lunch" }?.isLoggedToday == true)
    }

    @Test func loggingOnANewDayStartsFromZero() {
        let request = WatchAppRequest(day: 20261213, action: .logWater(grams: 237))
        let day = Self.sampleDay().applying(request)

        #expect(day.day == 20261213)
        #expect(day.water.grams == 237)
        #expect(day.calories.amount == 0)
    }
}

// MARK: - Requests from the watch

struct WatchAppRequestTests {

    @Test func requestsRoundTripThroughAWatchConnectivityDictionary() {
        let water = WatchAppRequest(day: 20261212, action: .logWater(grams: 500))
        let meal = WatchAppRequest(day: 20261212, action: .logUsualMeal(mealTime: "Breakfast"))

        #expect(WatchAppRequest.from(water.dictionary()) == water)
        #expect(WatchAppRequest.from(meal.dictionary()) == meal)
        #expect(WatchAppRequest.from(["other": 1]) == nil)
    }
}

// MARK: - The phone carrying them out

struct WatchAppRequestHandlerTests {

    private let eggs = UsualFood(fdcId: 1, name: "Eggs", portion: Portion(name: "egg", amount: 2, gramWeight: 50), mealTime: .breakfast)
    private let toast = UsualFood(fdcId: 2, name: "Toast", portion: Portion(name: "slice", amount: 1, gramWeight: 30), mealTime: .breakfast)
    private let salad = UsualFood(fdcId: 3, name: "Salad", portion: Portion(name: "cup", amount: 2, gramWeight: 50), mealTime: .lunch)

    private final class Log {
        var water: [(Double, SimpleDate)] = []
        var foods: [([UsualFood], MealTime, SimpleDate)] = []
    }

    private func handler(_ log: Log, handled: HandledWatchRequests = .init()) -> WatchAppRequestHandler {
        WatchAppRequestHandler(
            logWater: { log.water.append(($0, $1)) },
            logFoods: { foods, mealTime, day in
                log.foods.append((foods, mealTime, day))
                return foods.count
            },
            usuals: { [eggs, toast, salad] },
            handledRequests: handled
        )
    }

    @Test func waterIsLoggedOnTheRequestsDay() {
        let log = Log()
        var handler = handler(log)

        let outcome = handler.handle(WatchAppRequest(day: 20261211, action: .logWater(grams: 500)))

        #expect(outcome == .loggedWater)
        #expect(log.water.count == 1)
        #expect(log.water.first?.0 == 500)
        #expect(log.water.first?.1 == 20261211)
    }

    @Test func aUsualMealLogsThatMealsFoodsOnly() {
        let log = Log()
        var handler = handler(log)

        let outcome = handler.handle(WatchAppRequest(day: 20261212, action: .logUsualMeal(mealTime: "Breakfast")))

        #expect(outcome == .loggedUsualMeal(foodCount: 2))
        #expect(log.foods.count == 1)
        #expect(log.foods.first?.0.map(\.name) == ["Eggs", "Toast"])
        #expect(log.foods.first?.1 == .breakfast)
    }

    @Test func aRequestThatArrivesTwiceIsLoggedOnce() {
        let log = Log()
        var handler = handler(log)
        let request = WatchAppRequest(day: 20261212, action: .logWater(grams: 237))

        #expect(handler.handle(request) == .loggedWater)
        #expect(handler.handle(request) == .alreadyHandled)
        #expect(log.water.count == 1)
    }

    @Test func handledRequestsSurviveBeingSavedAndRead() {
        let log = Log()
        var first = handler(log)
        let request = WatchAppRequest(day: 20261212, action: .logWater(grams: 237))
        _ = first.handle(request)

        var second = handler(log, handled: HandledWatchRequests(rawValue: first.handledRequests.rawValue))

        #expect(second.handle(request) == .alreadyHandled)
        #expect(log.water.count == 1)
    }

    @Test func aMealWithoutUsualsLogsNothing() {
        let log = Log()
        var handler = handler(log)

        #expect(handler.handle(WatchAppRequest(day: 20261212, action: .logUsualMeal(mealTime: "Dinner"))) == .nothingToLog)
        #expect(handler.handle(WatchAppRequest(day: 20261212, action: .logUsualMeal(mealTime: "Brunch"))) == .nothingToLog)
        #expect(handler.handle(WatchAppRequest(day: 20261212, action: .logWater(grams: 0))) == .nothingToLog)
        #expect(log.foods.isEmpty)
        #expect(log.water.isEmpty)
    }

    @Test func onlyTheLastHundredRequestsAreRemembered() {
        let ids = (0..<120).map { _ in UUID() }
        let handled = ids.reduce(HandledWatchRequests()) { $0.recording($1) }

        #expect(handled.ids.count == HandledWatchRequests.limit)
        #expect(!handled.contains(ids[0]))
        #expect(handled.contains(ids[119]))
    }
}

// MARK: - Building the day on the phone

struct WatchAppDayBuilderTests {

    private let rdiLibrary = UsdaNutrientRdiLibrary.create()
    private let vitaminD = FdcNutrientGroupMapper.NutrientNumber_VitaminD_D2_Plus_D3
    private let vitaminC = FdcNutrientGroupMapper.NutrientNumber_VitaminC_TotalAscorbicAcid
    private let vitaminB12 = FdcNutrientGroupMapper.NutrientNumber_VitaminB12
    private let magnesium = FdcNutrientGroupMapper.NutrientNumber_Magnesium_Mg

    private func builder(
        user: User = .sample,
        calories: Double = 1200,
        amounts: [String: Double] = [:],
        vitaminIds: [String]? = nil,
        mineralIds: [String]? = nil,
        waterUnit: WaterUnit = .cups,
        recentWater: [Double] = [],
        usualCalories: [MealTime: Double] = [:],
        loggedMealTimes: Set<MealTime> = []
    ) -> WatchAppDayBuilder {
        let units = [vitaminD: "μg", vitaminC: "mg", vitaminB12: "μg", magnesium: "mg"]
        let names = [vitaminD: "Vitamin D", vitaminC: "Vitamin C", vitaminB12: "Vitamin B12", magnesium: "Magnesium"]
        var nutrients: [String: WatchAppDayBuilder.MeasuredNutrient] = [:]
        for id in units.keys {
            nutrients[id] = .init(name: names[id]!, amount: amounts[id] ?? 0, unitName: units[id]!)
        }
        return WatchAppDayBuilder(
            day: 20261212,
            calories: calories,
            carbs: 100,
            fat: 40,
            protein: 60,
            nutrients: nutrients,
            vitaminIds: vitaminIds ?? [vitaminD, vitaminC, vitaminB12],
            mineralIds: mineralIds ?? [magnesium],
            waterGrams: 474,
            waterUnit: waterUnit,
            recentWaterAmounts: recentWater,
            usuals: user.usuals,
            usualCalories: usualCalories,
            loggedMealTimes: loggedMealTimes,
            user: user,
            rdiLibrary: rdiLibrary
        )
    }

    private func target(_ id: String, user: User = .sample) -> Double {
        NutrientGoalDefaults.effectiveRdi(for: id, user: user, rdiLibrary: rdiLibrary)!.recommendedAmount
    }

    @Test func macrosAreMeasuredAgainstTheUsersGoals() {
        var user = User.sample
        user.calorieGoal = 1800
        user.proteinGoalGrams = 140

        let day = builder(user: user).build()

        #expect(day.calories == .init(amount: 1200, goal: 1800))
        #expect(day.protein == .init(amount: 60, goal: 140))
        #expect(day.carbs.goal == NutrientGoalDefaults.defaultCarbsGoal(for: user))
    }

    @Test func withoutGoalsTheDefaultsAreUsed() {
        let day = builder().build()
        #expect(day.calories.goal == NutrientGoalDefaults.defaultCalorieGoal(for: .sample))
        #expect(day.fat.goal == NutrientGoalDefaults.defaultFatGoal(for: .sample))
    }

    @Test func nutrientsComeInTheNutritionTabsOrderWithTheirTargets() {
        let day = builder(amounts: [magnesium: 210]).build()

        #expect(day.vitamins.map(\.id) == [vitaminD, vitaminC, vitaminB12])
        #expect(day.minerals.map(\.id) == [magnesium])
        let mg = day.nutrient(withId: magnesium)!
        #expect(mg.amount == 210)
        #expect(mg.unit == "mg")
        #expect(mg.target == target(magnesium))
    }

    @Test func theUsersOwnTargetIsUsed() {
        var user = User.sample
        user.micronutrientGoals[magnesium] = 300

        #expect(builder(user: user).build().nutrient(withId: magnesium)?.target == 300)
    }

    @Test func aSectionsOwnOrderAndHiddenNutrientsAreFollowed() {
        #expect(WatchAppDayBuilder.visibleIds(defaultOrder: ["a", "b", "c"], orderRaw: "", hiddenRaw: "") == ["a", "b", "c"])
        #expect(WatchAppDayBuilder.visibleIds(defaultOrder: ["a", "b", "c"], orderRaw: "", hiddenRaw: "b") == ["a", "c"])
        #expect(WatchAppDayBuilder.visibleIds(defaultOrder: ["a", "b", "c"], orderRaw: "c,a,b", hiddenRaw: "a") == ["c", "b"])
    }

    @Test func aNutrientWithoutANameOrUnitIsLeftOut() {
        let day = builder(vitaminIds: [vitaminD, "99999"]).build()
        #expect(day.vitamins.map(\.id) == [vitaminD])
    }

    @Test func theDietsGapsAreMarked() {
        var user = User.sample
        user.dietPreset = .plantBased

        let day = builder(user: user).build()

        #expect(day.nutrient(withId: vitaminD)?.isDietGap == true)
        #expect(day.nutrient(withId: vitaminB12)?.isDietGap == true)
        #expect(day.nutrient(withId: vitaminC)?.isDietGap == false)
    }

    @Test func theBiggestGapsAreTheLowestUnderTheirTargets() {
        let day = builder(amounts: [
            vitaminD: target(vitaminD) * 0.1,
            vitaminC: target(vitaminC) * 1.2,
            vitaminB12: target(vitaminB12) * 0.5,
            magnesium: target(magnesium) * 0.3,
        ]).build()

        #expect(day.gapIds == [vitaminD, magnesium, vitaminB12])
    }

    @Test func onATieTheDietsGapGoesFirst() {
        var user = User.sample
        user.dietPreset = .plantBased

        // Nothing has vitamin C, B12 or D yet; B12 and D are plant-based gaps.
        let day = builder(user: user, amounts: [magnesium: target(magnesium) * 0.5]).build()

        #expect(day.gapIds == [vitaminD, vitaminB12, vitaminC])
    }

    @Test func thereAreNoGapsBeforeAnythingIsLogged() {
        #expect(builder(calories: 0).build().gapIds.isEmpty)
    }

    @Test func waterHasTheGoalUnitAndTheWaterScreensAmounts() {
        var user = User.sample
        user.waterGoalGrams = 3000

        let day = builder(user: user, recentWater: [1.5, 2]).build()

        #expect(day.water.grams == 474)
        #expect(day.water.goalGrams == 3000)
        #expect(day.water.unit == "cups")
        // The defaults, then what the user typed last that isn't already a default.
        #expect(day.water.quickAmounts.map(\.label) == ["1 cup", "2 cups", "4 cups", "1.5 cups"])
        #expect(day.water.quickAmounts.last?.grams == WaterUnit.cups.toGrams(1.5))
    }

    @Test func usualMealsComeInMealOrderWithTheirFoodsAndCalories() {
        var user = User.sample
        user.usuals = [
            UsualFood(fdcId: 3, name: "Salmon", portion: Portion(name: "fillet", amount: 1, gramWeight: 150), mealTime: .dinner),
            UsualFood(fdcId: 1, name: "Eggs", portion: Portion(name: "egg", amount: 2, gramWeight: 50), mealTime: .breakfast),
            UsualFood(fdcId: 2, name: "Toast", portion: Portion(name: "slice", amount: 1, gramWeight: 30), mealTime: .breakfast),
        ]

        let day = builder(user: user, usualCalories: [.breakfast: 260, .dinner: 400], loggedMealTimes: [.breakfast]).build()

        #expect(day.usualMeals == [
            .init(mealTime: "Breakfast", foodNames: ["Eggs", "Toast"], calories: 260, isLoggedToday: true),
            .init(mealTime: "Dinner", foodNames: ["Salmon"], calories: 400, isLoggedToday: false),
        ])
    }
}

// MARK: - What the watch shows

struct WatchAppDayStateTests {

    private let today: SimpleDate = 20261212

    private func phoneDay(sentAt: Date = Date(timeIntervalSince1970: 1000), handled: [UUID] = []) -> WatchAppDay {
        var day = WatchAppDayTests.sampleDay()
        day.sentAt = sentAt
        day.handledRequestIds = handled
        return day
    }

    @Test func nothingShowsBeforeThePhoneSendsADay() {
        var state = WatchAppDayState()
        state.add(WatchAppRequest(day: today, action: .logWater(grams: 237)))
        #expect(state.display(on: today) == nil)
    }

    @Test func aLogFromTheWatchShowsOnTopOfThePhonesDay() {
        var state = WatchAppDayState()
        _ = state.receive(phoneDay())
        state.add(WatchAppRequest(day: today, action: .logWater(grams: 237)))
        state.add(WatchAppRequest(day: today, action: .logUsualMeal(mealTime: "Lunch")))

        let shown = state.display(on: today)

        #expect(shown?.water.grams == 711)
        #expect(shown?.calories.amount == 1550)
    }

    @Test func aLogThePhoneHasCountedIsntAddedTwice() {
        var state = WatchAppDayState()
        _ = state.receive(phoneDay(sentAt: Date(timeIntervalSince1970: 1000)))
        let water = WatchAppRequest(day: today, action: .logWater(grams: 237))
        state.add(water)

        // The phone's next day already has the water in it.
        var counted = phoneDay(sentAt: Date(timeIntervalSince1970: 2000), handled: [water.id])
        counted.water.grams = 711
        let taken = state.receive(counted)
        #expect(taken)

        #expect(state.pendingRequests.isEmpty)
        #expect(state.display(on: today)?.water.grams == 711)
    }

    @Test func aLogThePhoneHasntSeenYetStaysOnTop() {
        var state = WatchAppDayState()
        _ = state.receive(phoneDay(sentAt: Date(timeIntervalSince1970: 1000)))
        state.add(WatchAppRequest(day: today, action: .logWater(grams: 237)))

        _ = state.receive(phoneDay(sentAt: Date(timeIntervalSince1970: 2000)))

        #expect(state.pendingRequests.count == 1)
        #expect(state.display(on: today)?.water.grams == 711)
    }

    @Test func anOlderDayFromThePhoneIsIgnored() {
        var state = WatchAppDayState()
        _ = state.receive(phoneDay(sentAt: Date(timeIntervalSince1970: 2000)))
        var older = phoneDay(sentAt: Date(timeIntervalSince1970: 1000))
        older.calories.amount = 5

        let taken = state.receive(older)
        #expect(!taken)
        #expect(state.display(on: today)?.calories.amount == 1200)
    }

    @Test func afterMidnightTheWatchShowsZeroUntilThePhoneCatchesUp() {
        var state = WatchAppDayState()
        _ = state.receive(phoneDay())
        // Logged yesterday, never confirmed.
        state.add(WatchAppRequest(day: today, action: .logWater(grams: 237)))

        let tomorrow = state.display(on: 20261213)

        #expect(tomorrow?.water.grams == 0)
        #expect(tomorrow?.calories.amount == 0)
        #expect(tomorrow?.calories.goal == 2000)
    }

    @Test func stateSurvivesBeingSaved() {
        let defaults = UserDefaults(suiteName: "WatchAppDayStateTests-\(UUID())")!
        let store = WatchAppDayStore(defaults: defaults)
        var state = WatchAppDayState()
        _ = state.receive(phoneDay())
        state.add(WatchAppRequest(day: today, action: .logWater(grams: 237)))

        store.save(state)

        #expect(store.load() == state)
    }

    @Test func aComplicationShowsTodayNowAndZeroFromMidnight() throws {
        var state = WatchAppDayState()
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 15)))
        var day = phoneDay()
        day.day = SimpleDate(date: now)!
        _ = state.receive(day)

        let timeline = state.timeline(from: now)

        #expect(timeline.count == 2)
        #expect(timeline[0].date == now)
        #expect(timeline[0].day?.calories.amount == 1200)
        #expect(timeline[1].date == Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 13)))
        #expect(timeline[1].day?.day == 20261213)
        #expect(timeline[1].day?.calories.amount == 0)
    }

    @Test func theDemoDaysGapsAreItsLowestNutrients() {
        let demo = WatchAppDay.demo(on: today)
        let lowest = WatchAppDayBuilder.gapIds(in: demo.nutrients, hasLoggedAnything: true)
        #expect(demo.gapIds == lowest)
    }
}

/// 4.8 build 108's corner complications cut "1,420" to "1,4…" on a 45mm watch.
struct ComplicationTextTests {

    private func nutrient(_ id: String, _ name: String, amount: Double = 248, target: Double = 400) -> WatchAppDay.Nutrient {
        WatchAppDay.Nutrient(id: id, name: name, amount: amount, unit: "mg", target: target, isDietGap: false)
    }

    @Test func numbersHaveNoThousandsSeparator() {
        #expect(ComplicationText.number(1420.4) == "1420")
        #expect(ComplicationText.number(12000) == "12000")
        #expect(ComplicationText.number(0) == "0")
    }

    @Test func caloriesFitAnInlineComplication() {
        let text = ComplicationText.calories(WatchAppDay.Goal(amount: 1420, goal: 2000))
        #expect(text == "1420/2000 kcal")
        #expect(text.count <= 16)
    }

    @Test func waterIsInTheUsersUnit() {
        let cups = WatchAppDay.Water(grams: 5 * 237, goalGrams: 2750, unit: "cups", quickAmounts: [])
        #expect(ComplicationText.water(cups) == "5/11.6 cups")
        let millilitres = WatchAppDay.Water(grams: 1200, goalGrams: 2750, unit: "mL", quickAmounts: [])
        #expect(ComplicationText.water(millilitres) == "1200/2750 mL")
        #expect(ComplicationText.waterAmount(946, unit: "fl oz") == "32")
    }

    @Test func longNutrientNamesAreShortened() {
        #expect(ComplicationText.name(of: nutrient("304", "Magnesium")) == "Magnesium")
        #expect(ComplicationText.name(of: nutrient("328", "Vitamin D")) == "Vitamin D")
        #expect(ComplicationText.name(of: nutrient("418", "Vitamin B12")) == "Vit B12")
        #expect(ComplicationText.name(of: nutrient("410", "Pantothenic Acid")) == "B5")
        #expect(ComplicationText.nutrient(nutrient("304", "Magnesium")) == "Magnesium 62%")
    }

    @Test func everyNutrientNameFitsInTenCharacters() {
        let names = WatchAppDay.demo().nutrientChoices
        #expect(!names.isEmpty)
        for nutrient in names {
            #expect(ComplicationText.name(of: nutrient).count <= 10, "\(nutrient.name)")
        }
    }
}
