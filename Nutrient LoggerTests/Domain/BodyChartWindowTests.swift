//
//  BodyChartWindowTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import Testing

struct BodyChartRangeTests {

    @Test func theOldStoredPeriodsStillRead() {
        #expect(BodyChartRange(storedValue: "1M") == .oneMonth)
        #expect(BodyChartRange(storedValue: "3M") == .threeMonths)
        #expect(BodyChartRange(storedValue: "6M") == .sixMonths)
        #expect(BodyChartRange(storedValue: "12M") == .oneYear)
        #expect(BodyChartRange(storedValue: "") == .oneMonth)
        #expect(BodyChartRange(storedValue: "SinceGoalStart") == .sinceGoalStart)
    }
}

struct BodyChartWindowTests {

    private let today: SimpleDate = 20261212

    private func day(_ date: Date) -> SimpleDate { SimpleDate(date: date)! }

    /// The first and last days a window shows in full.
    private func days(_ window: BodyChartWindow) -> (SimpleDate, SimpleDate) {
        (day(window.start.addingTimeInterval(BodyChartWindow.day / 2)), day(window.end.addingTimeInterval(-BodyChartWindow.day / 2)))
    }

    @Test func eachRangeEndsToday() {
        #expect(days(.forRange(.oneWeek, today: today)) == (20261206, 20261212))
        #expect(days(.forRange(.oneMonth, today: today)) == (20261112, 20261212))
        #expect(days(.forRange(.threeMonths, today: today)) == (20260912, 20261212))
        #expect(days(.forRange(.sixMonths, today: today)) == (20260612, 20261212))
        #expect(days(.forRange(.oneYear, today: today)) == (20251212, 20261212))
    }

    @Test func allTimeStartsAtTheFirstReading() {
        #expect(days(.forRange(.all, today: today, earliest: 20240301)) == (20240301, 20261212))
        // Never less than a week, and a month with nothing logged.
        #expect(days(.forRange(.all, today: today, earliest: 20261210)) == (20261206, 20261212))
        #expect(days(.forRange(.all, today: today)) == (20261112, 20261212))
    }

    @Test func aCustomRangeShowsItsDays() {
        #expect(days(.forRange(.custom, today: today, customStart: 20260101, customEnd: 20260331)) == (20260101, 20260331))
        // At least a week.
        #expect(days(.forRange(.custom, today: today, customStart: 20260101, customEnd: 20260102)) == (20260101, 20260107))
    }

    @Test func aCustomRangeWithoutDaysShowsAMonth() {
        #expect(days(.forRange(.custom, today: today)) == (20261112, 20261212))
        #expect(days(.forRange(.custom, today: today, customStart: 20260301, customEnd: 20260101)) == (20261112, 20261212))
    }

    @Test func sinceGoalStartBeginsOnTheStartDay() {
        #expect(days(.forRange(.sinceGoalStart, today: today, goalStart: 20261101)) == (20261101, 20261212))
        #expect(days(.forRange(.sinceGoalStart, today: today)) == (20261112, 20261212))
    }

    @Test func aLaterDeadlineStretchesTheWindowToIt() {
        #expect(days(.forRange(.oneMonth, today: today, deadline: 20270301)) == (20261112, 20270301))
        #expect(days(.forRange(.oneMonth, today: today, deadline: 20261201)) == (20261112, 20261212))
    }

    @Test func theDomainReachesEveryReadingAndTheDeadline() {
        let window = BodyChartWindow.forRange(.oneMonth, today: today)
        let domain = window.domain(readings: [20250105, 20261210], deadline: 20270101)
        #expect(days(domain) == (20250105, 20270101))
        // Never smaller than the window.
        #expect(window.domain(readings: [20261201]) == window)
    }

    @Test func aPinchZoomsAroundTheMiddle() {
        let domain = BodyChartWindow(first: 20250101, last: 20261212)
        let window = BodyChartWindow(first: 20260601, last: 20260630)
        let zoomed = window.zoomed(by: 2, within: domain)

        #expect(abs(zoomed.length - window.length / 2) < 1)
        #expect(abs(zoomed.start.addingTimeInterval(zoomed.length / 2).timeIntervalSince(window.start.addingTimeInterval(window.length / 2))) < 1)
    }

    @Test func aPinchStopsAtAWeekAndAtEverything() {
        let domain = BodyChartWindow(first: 20260101, last: 20261212)
        let window = BodyChartWindow(first: 20260601, last: 20260630)

        #expect(window.zoomed(by: 100, within: domain).length == BodyChartWindow.shortest)
        #expect(window.zoomed(by: 0.01, within: domain) == domain)
    }

    @Test func aWindowPastTheEndIsPulledBackIn() {
        let domain = BodyChartWindow(first: 20260101, last: 20261212)
        let late = BodyChartWindow(first: 20261201, last: 20270101)
        let clamped = late.clamped(to: domain)

        #expect(clamped.end == domain.end)
        #expect(abs(clamped.length - late.length) < 1)
    }

    private func isClose(_ range: ClosedRange<Double>, _ expected: ClosedRange<Double>) -> Bool {
        abs(range.lowerBound - expected.lowerBound) < 0.000_1 && abs(range.upperBound - expected.upperBound) < 0.000_1
    }

    @Test func theValueAxisFitsTheReadingsAndTheGoal() {
        #expect(isClose(BodyChartWindow.valueDomain(values: [100, 200], goal: nil, padding: .proportional(0.02), empty: 0...1), 98...204))
        #expect(isClose(BodyChartWindow.valueDomain(values: [180], goal: 160, padding: .proportional(0.02), empty: 0...1), 156.8...183.6))
        #expect(isClose(BodyChartWindow.valueDomain(values: [1, 3], goal: nil, padding: .points(2), empty: 0...1), 0...5))
        #expect(BodyChartWindow.valueDomain(values: [], goal: nil, padding: .points(2), empty: 10...40) == 10...40)
    }
}

struct BodyGoalProgressTests {

    private let readings: [(date: SimpleDate, value: Double)] = [
        (20261020, 192),
        (20261101, 190),
        (20261115, 188),
        (20261210, 185.8),
    ]

    @Test func progressRunsFromTheFirstReadingSinceTheStart() throws {
        let progress = try #require(BodyGoalProgress(readings: readings, startDate: 20261101, goal: 180))

        #expect(progress.startValue == 190)
        #expect(progress.currentValue == 185.8)
        #expect(abs(progress.fraction! - 0.42) < 0.001)
        #expect(progress.summary(unit: "lbs", since: "Nov 1") == "Down 4.2 of 10 lbs since Nov 1 (42%)")
    }

    @Test func aStartBetweenReadingsUsesTheNextReading() {
        let progress = BodyGoalProgress(readings: readings, startDate: 20261105, goal: 180)
        #expect(progress?.startValue == 188)
    }

    @Test func movingAwayFromTheGoalSaysSo() {
        let progress = BodyGoalProgress(startValue: 20, currentValue: 21.5, goal: 15)
        #expect(progress.summary(unit: "%", since: "Nov 1") == "Up 1.5% since Nov 1")
    }

    @Test func gainingTowardAGoalCountsUp() {
        let progress = BodyGoalProgress(startValue: 30, currentValue: 31, goal: 34)
        #expect(progress.summary(unit: "in", since: "Oct 3") == "Up 1 of 4 in since Oct 3 (25%)")
    }

    @Test func noReadingSinceTheStartMeansNoProgress() {
        #expect(BodyGoalProgress(readings: readings, startDate: 20261211, goal: 180) == nil)
        #expect(BodyGoalProgress(readings: [], startDate: 20261101, goal: 180) == nil)
    }

    @Test func noChangeAndAlreadyAtTheGoal() {
        #expect(BodyGoalProgress(startValue: 190, currentValue: 190, goal: 180).summary(unit: "lbs", since: "Nov 1") == "No change since Nov 1")
        #expect(BodyGoalProgress(startValue: 180, currentValue: 179, goal: 180).summary(unit: "lbs", since: "Nov 1") == nil)
    }
}
