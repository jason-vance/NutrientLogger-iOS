//
//  DailySummaryTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import Testing

struct DailySummaryTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func summary(at date: Date, calories: Double) -> DailySummary {
        DailySummary(date: date, calories: calories, protein: 0, carbs: 0, fat: 0)
    }

    @Test func todaysSummaryIsChosen() {
        let yesterday = summary(at: date(11, 0), calories: 1800)
        let today = summary(at: date(12, 0), calories: 600)

        let chosen = DailySummary.choose(for: date(12, 9), in: [yesterday, today], calendar: calendar)

        #expect(chosen?.calories == 600)
    }

    @Test func yesterdaysSummaryIsNotShownToday() {
        let yesterday = summary(at: date(11, 21, 30), calories: 1800)

        #expect(DailySummary.choose(for: date(12, 0), in: [yesterday], calendar: calendar) == nil)
        #expect(DailySummary.choose(for: date(12, 7), in: [yesterday], calendar: calendar) == nil)
    }

    @Test func theNewestOfSeveralSummariesFromOneDayIsChosen() {
        // Before 4.8 a summary was added after every log.
        let morning = summary(at: date(12, 8, 15), calories: 400)
        let lunch = summary(at: date(12, 12, 40), calories: 1100)
        let snack = summary(at: date(12, 15, 5), calories: 1300)

        let chosen = DailySummary.choose(for: date(12, 20), in: [lunch, snack, morning], calendar: calendar)

        #expect(chosen?.calories == 1300)
    }

    @Test func noSummariesMeansNothingToShow() {
        #expect(DailySummary.choose(for: date(12, 9), in: [], calendar: calendar) == nil)
    }

    @Test func aDaysSummaryIsStoredAtTheStartOfThatDay() {
        #expect(DailySummary.storageDate(for: date(12, 15, 42), calendar: calendar) == date(12, 0))
        #expect(DailySummary.storageDate(for: date(12, 0), calendar: calendar) == date(12, 0))
    }
}
