//
//  JanuaryChallengeTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/5/26.
//

import Foundation
import Testing

struct JanuaryChallengeTests {

    private func day(_ month: Int, _ day: Int, year: Int = 2027) -> SimpleDate {
        SimpleDate(year: year, month: month, day: day)!
    }

    private var january: JanuaryChallenge.Period {
        JanuaryChallenge.period(containing: day(1, 15))!
    }

    private func food(_ mealTime: MealTime, on date: SimpleDate) -> ConsumedFood {
        ConsumedFood(
            fdcId: 1,
            name: "Test Food",
            portionAmount: 1,
            portionGramWeight: 100,
            portionName: "serving",
            dateLogged: date,
            mealTime: mealTime
        )
    }

    /// Breakfast, lunch and dinner on each date: full by every meal count.
    private func fullDay(_ dates: SimpleDate...) -> [ConsumedFood] {
        dates.flatMap { date in
            [MealTime.breakfast, .lunch, .dinner].map { food($0, on: date) }
        }
    }

    private func status(
        fullDays: [SimpleDate],
        today: SimpleDate,
        lookDate: SimpleDate? = nil
    ) -> JanuaryChallenge.Status {
        JanuaryChallenge.status(
            fullDays: fullDays,
            period: january,
            today: today,
            lookDateRaw: lookDate.map { Int($0) } ?? 0
        )
    }

    // MARK: - Period

    @Test func runsFromJanuaryFirstWithAWeekToFinishAndAnotherToLook() {
        #expect(january == JanuaryChallenge.Period(
            start: day(1, 1),
            lastStart: day(1, 31),
            end: day(2, 6),
            lastLook: day(2, 13)
        ))
        #expect(JanuaryChallenge.period(containing: day(1, 1)) == january)
        #expect(JanuaryChallenge.period(containing: day(2, 6)) == january)
        #expect(JanuaryChallenge.period(containing: day(2, 13)) == january)
    }

    @Test func isOffOutsideThoseDays() {
        #expect(JanuaryChallenge.period(containing: day(12, 31, year: 2026)) == nil)
        #expect(JanuaryChallenge.period(containing: day(2, 14)) == nil)
        #expect(JanuaryChallenge.period(containing: day(7, 4)) == nil)
    }

    @Test func isOffWhereTheCalendarHasNoJanuary() {
        for identifier in [Calendar.Identifier.persian, .hebrew, .islamicUmmAlQura, .chinese] {
            #expect(JanuaryChallenge.period(containing: day(1, 15), calendar: Calendar(identifier: identifier)) == nil)
        }
        // These number their years differently and their months the same.
        for identifier in [Calendar.Identifier.gregorian, .iso8601, .buddhist, .japanese, .republicOfChina] {
            #expect(JanuaryChallenge.period(containing: day(1, 15), calendar: Calendar(identifier: identifier)) == january)
        }
    }

    @Test func thePreviewRunsFromLastMonthThroughThisOne() {
        #expect(JanuaryChallenge.previewPeriod(containing: day(12, 5, year: 2026)) == JanuaryChallenge.Period(
            start: day(11, 1, year: 2026),
            lastStart: day(12, 31, year: 2026),
            end: day(1, 6),
            lastLook: day(1, 13)
        ))
        // Last month can be last year's.
        #expect(JanuaryChallenge.previewPeriod(containing: day(1, 3)) == JanuaryChallenge.Period(
            start: day(12, 1, year: 2026),
            lastStart: day(1, 31),
            end: day(2, 6),
            lastLook: day(2, 13)
        ))
    }

    @Test func thePreviewHasRoomForSevenDaysEvenOnTheFirstOfAMonth() {
        let today = day(12, 1, year: 2026)
        let preview = JanuaryChallenge.previewPeriod(containing: today)
        let nothingYet = JanuaryChallenge.progress([], mealsPerDay: .one, in: preview, today: today, lookDateRaw: 0)
        #expect(nothingYet.status == .counting(fullDays: 0, isTodayFull: false))

        let dates = (20...26).map { day(11, $0, year: 2026) }
        let filledIn = JanuaryChallenge.progress(
            dates.flatMap { fullDay($0) },
            mealsPerDay: .threeOrMore,
            in: preview,
            today: today,
            lookDateRaw: 0
        )
        #expect(filledIn.fullDays == dates)
        #expect(filledIn.status == .lookReady)
    }

    // MARK: - Counting days

    @Test func countsFullDaysThatNeedNotBeInARow() {
        let foods = fullDay(day(1, 2), day(1, 5), day(1, 9))
        let days = JanuaryChallenge.fullDays(foods, mealsPerDay: .threeOrMore, in: january, through: day(1, 10))
        #expect(days == [day(1, 2), day(1, 5), day(1, 9)])
    }

    @Test func leavesOutDaysThatAreNotFull() {
        let foods = fullDay(day(1, 2)) + [food(.breakfast, on: day(1, 3)), food(.lunch, on: day(1, 3))]
        let days = JanuaryChallenge.fullDays(foods, mealsPerDay: .threeOrMore, in: january, through: day(1, 10))
        #expect(days == [day(1, 2)])
    }

    @Test func goesByHowManyMealsTheUserEats() {
        let foods = [food(.afternoonSnack, on: day(1, 2)), food(.dinner, on: day(1, 3)), food(.lunch, on: day(1, 3))]
        #expect(JanuaryChallenge.fullDays(foods, mealsPerDay: .one, in: january, through: day(1, 10))
            == [day(1, 2), day(1, 3)])
        #expect(JanuaryChallenge.fullDays(foods, mealsPerDay: .two, in: january, through: day(1, 10))
            == [day(1, 3)])
        #expect(JanuaryChallenge.fullDays(foods, mealsPerDay: .threeOrMore, in: january, through: day(1, 10)).isEmpty)
    }

    @Test func leavesOutDaysBeforeJanuaryAndAfterToday() {
        let foods = fullDay(day(12, 31, year: 2026), day(1, 1), day(1, 8))
        let days = JanuaryChallenge.fullDays(foods, mealsPerDay: .threeOrMore, in: january, through: day(1, 7))
        #expect(days == [day(1, 1)])
    }

    @Test func countsDaysInTheWeekAfterJanuaryAndNoneLater() {
        let foods = fullDay(day(1, 31), day(2, 6), day(2, 7))
        let days = JanuaryChallenge.fullDays(foods, mealsPerDay: .threeOrMore, in: january, through: day(2, 10))
        #expect(days == [day(1, 31), day(2, 6)])
    }

    @Test func keepsTheFirstSevenDays() {
        let dates = (1...9).map { day(1, $0) }
        let foods = dates.flatMap { fullDay($0) }
        let days = JanuaryChallenge.fullDays(foods, mealsPerDay: .threeOrMore, in: january, through: day(1, 9))
        #expect(days == Array(dates.prefix(7)))
    }

    // MARK: - Status

    @Test func countsFromTheFirstOfJanuary() {
        #expect(status(fullDays: [], today: day(1, 1)) == .counting(fullDays: 0, isTodayFull: false))
    }

    @Test func saysWhetherTodayIsOneOfTheDays() {
        let days = [day(1, 2), day(1, 4)]
        #expect(status(fullDays: days, today: day(1, 4)) == .counting(fullDays: 2, isTodayFull: true))
        #expect(status(fullDays: days, today: day(1, 5)) == .counting(fullDays: 2, isTodayFull: false))
    }

    @Test func theLookIsReadyOnceSevenDaysAreIn() {
        let days = (1...7).map { day(1, $0) }
        #expect(status(fullDays: days, today: day(1, 7)) == .lookReady)
        #expect(status(fullDays: days, today: day(1, 20)) == .lookReady)
        #expect(status(fullDays: days, today: day(2, 6)) == .lookReady)
    }

    @Test func theLookCanBeReopenedTheDayItWasOpenedAndThenItIsGone() {
        let days = (1...7).map { day(1, $0) }
        #expect(status(fullDays: days, today: day(1, 7), lookDate: day(1, 7)) == .lookReady)
        #expect(status(fullDays: days, today: day(1, 8), lookDate: day(1, 7)) == .hidden)
        #expect(status(fullDays: days, today: day(2, 6), lookDate: day(1, 7)) == .hidden)
    }

    @Test func aFinishedLookWaitsAWeekAfterTheLastDayThatCounts() {
        // Finished on the last evening, February 6, and not opened until later.
        let days = [day(1, 31)] + (1...6).map { day(2, $0) }
        #expect(status(fullDays: days, today: day(2, 7)) == .lookReady)
        #expect(status(fullDays: days, today: day(2, 13)) == .lookReady)
        #expect(status(fullDays: days, today: day(2, 13), lookDate: day(2, 13)) == .lookReady)
        #expect(status(fullDays: days, today: day(2, 13), lookDate: day(2, 7)) == .hidden)
    }

    @Test func nothingIsLeftToCountAfterTheLastDayThatCounts() {
        let days = [day(1, 31)] + (1...5).map { day(2, $0) }
        #expect(status(fullDays: days, today: day(2, 6)) == .counting(fullDays: 6, isTodayFull: false))
        #expect(status(fullDays: days, today: day(2, 7)) == .hidden)
        #expect(status(fullDays: days, today: day(2, 13)) == .hidden)
    }

    @Test func theCardCountsAgainIfADayIsLostTheDayTheLookWasOpened() {
        // The look was opened on the 7th, then food was deleted from one of the days.
        let days = (1...6).map { day(1, $0) }
        #expect(status(fullDays: days, today: day(1, 7), lookDate: day(1, 7))
            == .counting(fullDays: 6, isTodayFull: false))
        #expect(status(fullDays: days, today: day(1, 8), lookDate: day(1, 7)) == .hidden)
    }

    @Test func aLookDatedAfterTodayCountsAsUsed() {
        // The phone's clock was ahead when it was opened.
        let days = (1...7).map { day(1, $0) }
        #expect(status(fullDays: days, today: day(1, 8), lookDate: day(1, 10)) == .hidden)
    }

    @Test func aLookFromAnEarlierYearDoesNotUseUpThisOne() {
        let days = (1...7).map { day(1, $0) }
        #expect(status(fullDays: days, today: day(1, 8), lookDate: day(1, 9, year: 2026)) == .lookReady)
    }

    @Test func canBeStartedOnTheLastDayOfJanuary() {
        #expect(status(fullDays: [], today: day(1, 31)) == .counting(fullDays: 0, isTodayFull: false))
    }

    @Test func cannotBeStartedInFebruary() {
        #expect(status(fullDays: [], today: day(2, 1)) == .hidden)
        #expect(status(fullDays: [day(2, 1)], today: day(2, 1)) == .hidden)
    }

    @Test func someoneWhoStartedInJanuaryCanFinishInTheWeekAfter() {
        let days = [day(1, 31), day(2, 1), day(2, 2)]
        #expect(status(fullDays: days, today: day(2, 2)) == .counting(fullDays: 3, isTodayFull: true))
        #expect(status(fullDays: days, today: day(2, 3)) == .counting(fullDays: 3, isTodayFull: false))
    }

    @Test func isHiddenOnceItCanNoLongerBeFinished() {
        // Three days in, and February 4 to 6 could add three more at most.
        let days = [day(1, 20), day(1, 25), day(1, 31)]
        #expect(status(fullDays: days, today: day(2, 3)) == .counting(fullDays: 3, isTodayFull: false))
        #expect(status(fullDays: days, today: day(2, 4)) == .hidden)
        // A full day today doesn't leave today to log again.
        let fourDays = days + [day(2, 4)]
        #expect(status(fullDays: fourDays, today: day(2, 4)) == .hidden)
    }

    @Test func progressPutsThePeriodTheDaysAndTheStatusTogether() {
        let foods = fullDay(day(1, 2), day(1, 3))
        let progress = JanuaryChallenge.progress(
            foods,
            mealsPerDay: .threeOrMore,
            in: january,
            today: day(1, 3),
            lookDateRaw: 0
        )
        #expect(progress == JanuaryChallenge.Progress(
            period: january,
            fullDays: [day(1, 2), day(1, 3)],
            status: .counting(fullDays: 2, isTodayFull: true)
        ))
    }

    @Test func progressStillFindsAFinishedWeekWhileTheLookWaits() {
        let dates = [day(1, 31)] + (1...6).map { day(2, $0) }
        // February 8 is past the last day that counts.
        let foods = dates.flatMap { fullDay($0) } + fullDay(day(2, 8))
        let progress = JanuaryChallenge.progress(
            foods,
            mealsPerDay: .threeOrMore,
            in: january,
            today: day(2, 9),
            lookDateRaw: 0
        )
        #expect(progress == JanuaryChallenge.Progress(period: january, fullDays: dates, status: .lookReady))
    }

    // MARK: - Wording

    @Test func theTitleNamesTheDiet() {
        #expect(JanuaryChallenge.title(diet: .carnivore) == "Your carnivore week")
        #expect(JanuaryChallenge.title(diet: .ketoLowCarb) == "Your keto week")
        #expect(JanuaryChallenge.title(diet: .plantBased) == "Your plant-based week")
        #expect(JanuaryChallenge.title(diet: .balanced) == "Your January week")
        #expect(JanuaryChallenge.title(diet: nil) == "Your January week")
        #expect(JanuaryChallenge.lookReadyTitle(diet: .paleo) == "Your paleo week is in")
    }

    @Test func theDayLabelIsTheDayBeingWorkedOn() {
        #expect(JanuaryChallenge.dayLabel(fullDays: 0, isTodayFull: false) == "Day 1 of 7")
        #expect(JanuaryChallenge.dayLabel(fullDays: 2, isTodayFull: false) == "Day 3 of 7")
        #expect(JanuaryChallenge.dayLabel(fullDays: 3, isTodayFull: true) == "Day 3 of 7")
        #expect(JanuaryChallenge.dayLabel(fullDays: 6, isTodayFull: false) == "Day 7 of 7")
    }

    @Test func theCaptionAsksForTodaysMealsByMealCount() {
        #expect(JanuaryChallenge.caption(fullDays: 0, isTodayFull: false, mealsPerDay: .one)
            == "Log today's meal to finish day 1. After day 7 you'll see what your week ran short on.")
        #expect(JanuaryChallenge.caption(fullDays: 2, isTodayFull: false, mealsPerDay: .two)
            == "Log both of today's meals to finish day 3. After day 7 you'll see what your week ran short on.")
        #expect(JanuaryChallenge.caption(fullDays: 6, isTodayFull: false, mealsPerDay: .threeOrMore)
            == "Log breakfast, lunch and dinner today to finish day 7. After day 7 you'll see what your week ran short on.")
    }

    @Test func theCaptionSaysWhenTodayIsIn() {
        #expect(JanuaryChallenge.caption(fullDays: 3, isTodayFull: true, mealsPerDay: .threeOrMore)
            == "Day 3 is in. After day 7 you'll see what your week ran short on.")
    }

    // MARK: - Analytics

    @Test func reportsEachDayNumberOnce() {
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 0, period: january, reportedRaw: 0).isEmpty)
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 1, period: january, reportedRaw: 0) == [1])

        let afterOne = JanuaryChallenge.reportedRaw(fullDayCount: 1, period: january)
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 1, period: january, reportedRaw: afterOne).isEmpty)
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 4, period: january, reportedRaw: afterOne) == [2, 3, 4])
    }

    @Test func doesNotReportADayAgainAfterTheCountDrops() {
        let afterThree = JanuaryChallenge.reportedRaw(fullDayCount: 3, period: january)
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 2, period: january, reportedRaw: afterThree).isEmpty)
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 3, period: january, reportedRaw: afterThree).isEmpty)
    }

    @Test func startsFromZeroTheNextJanuary() {
        let lastYear = JanuaryChallenge.period(containing: day(1, 15, year: 2026))!
        let reported = JanuaryChallenge.reportedRaw(fullDayCount: 7, period: lastYear)
        #expect(JanuaryChallenge.unreportedDays(fullDayCount: 2, period: january, reportedRaw: reported) == [1, 2])
    }
}
