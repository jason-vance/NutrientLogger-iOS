//
//  ReviewRequestTriggerTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 11/6/26.
//

import Foundation
import Testing

struct ReviewRequestTriggerTests {

    private let today = SimpleDate(year: 2026, month: 11, day: 6)!

    private func shouldRequest(
        loggedDays: Int = 3,
        fullDay: Bool = true,
        sawRecapOrPaywall: Bool = false,
        lastRequested: SimpleDate? = nil,
        optedOut: Bool = false
    ) -> Bool {
        ReviewRequestTrigger.shouldRequest(
            loggedDayCount: loggedDays,
            isFullLoggingDay: fullDay,
            sawRecapOrPaywallThisSession: sawRecapOrPaywall,
            lastRequestedDate: lastRequested,
            hasOptedOut: optedOut,
            today: today
        )
    }

    @Test func asksOnAFullDayOnceThreeDaysAreLogged() {
        #expect(shouldRequest(loggedDays: 3))
        #expect(shouldRequest(loggedDays: 30))
    }

    @Test func waitsForThreeLoggedDays() {
        #expect(!shouldRequest(loggedDays: 2))
        #expect(!shouldRequest(loggedDays: 0))
    }

    @Test func waitsForAFullDay() {
        #expect(!shouldRequest(fullDay: false))
    }

    @Test func staysAwayAfterTheRecapOrAPaywall() {
        #expect(!shouldRequest(sawRecapOrPaywall: true))
    }

    @Test func spacesRequestsOut() {
        #expect(!shouldRequest(lastRequested: today))
        #expect(!shouldRequest(lastRequested: today.adding(days: -119)))
        #expect(shouldRequest(lastRequested: today.adding(days: -120)))
    }

    @Test func respectsAnEarlierOptOut() {
        #expect(!shouldRequest(optedOut: true))
    }

    // MARK: - Counting logged days

    private func food(_ date: SimpleDate, _ mealTime: MealTime = .dinner) -> ConsumedFood {
        ConsumedFood(fdcId: 1, name: "Eggs", portionAmount: 1, portionGramWeight: 50, portionName: "large",
                     dateLogged: date, mealTime: mealTime)
    }

    @Test func countsEachLoggedDayOnce() {
        let foods = [
            food(today, .breakfast), food(today, .dinner),
            food(today.adding(days: -1)),
            food(today.adding(days: -9)),
        ]

        #expect(ReviewRequestTrigger.loggedDayCount(foods, through: today) == 3)
        #expect(ReviewRequestTrigger.loggedDayCount([], through: today) == 0)
    }

    @Test func daysNeedNotBeConsecutive() {
        let foods = [food(today), food(today.adding(days: -4)), food(today.adding(days: -30))]

        #expect(ReviewRequestTrigger.loggedDayCount(foods, through: today) == 3)
    }

    @Test func foodLoggedAheadForALaterDayDoesNotCount() {
        let foods = [food(today), food(today.adding(days: 1)), food(today.adding(days: 2))]

        #expect(ReviewRequestTrigger.loggedDayCount(foods, through: today) == 1)
    }
}

@MainActor
struct PromptSessionTests {

    @Test func aRecapOrPaywallMarksTheVisitUntilTheAppIsLeft() {
        PromptSession.appEnteredBackground()
        #expect(!PromptSession.sawRecapOrPaywall)

        PromptSession.recapOrPaywallShown()
        #expect(PromptSession.sawRecapOrPaywall)

        PromptSession.appEnteredBackground()
        #expect(!PromptSession.sawRecapOrPaywall)
    }
}
