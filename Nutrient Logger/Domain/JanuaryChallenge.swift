//
//  JanuaryChallenge.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/5/26.
//

import Foundation

/// The January challenge: log seven full days and get one free look at what that week ran short
/// on, which is the Weekly Nutrient Watch that otherwise comes with Premium. The App Store's
/// In-App Event for January points at it, so its card is on the Nutrition tab all through January.
///
/// It can be started on any day in January. Someone who starts on the 31st still needs a week, so
/// full days count through February 6. The look then waits another week, through February 13, so
/// that finishing on the last evening doesn't mean missing it.
enum JanuaryChallenge {

    /// Full days it takes (see `FullLoggingDay`). They needn't be in a row.
    static let goal = 7

    /// The month it can be started in.
    static let month = 1

    /// The day the look was first opened, as a `SimpleDate`. 0 until it has been.
    static let lookDateKey = "januaryChallengeLookDate"

    /// How far `january_challenge_day` has been sent (see `reportedRaw`).
    static let reportedKey = "januaryChallengeDaysReported"

    /// Debug builds only: run the challenge now, to try the card out when it isn't January (see
    /// `previewPeriod`). Switched from the debug menu on the Profile tab.
    static let debugPreviewKey = "debugJanuaryChallengePreview"

    /// The days one year's challenge covers.
    struct Period: Equatable {
        let start: SimpleDate
        /// The last day it can be started on: the end of the month.
        let lastStart: SimpleDate
        /// The last day that counts, `goal - 1` days after `lastStart`.
        let end: SimpleDate
        /// The last day the look can be opened, `goal` days after `end`.
        let lastLook: SimpleDate

        func contains(_ date: SimpleDate) -> Bool {
            date >= start && date <= lastLook
        }
    }

    /// The challenge `today` falls in, if any.
    ///
    /// - Parameter calendar: The device's. This app's dates are numbered by it (see
    ///   `SimpleDate`), and where its first month isn't January there's no January challenge.
    static func period(containing today: SimpleDate, calendar: Calendar = .current) -> Period? {
        guard hasJanuary(calendar),
              let start = SimpleDate(year: today.year, month: month, day: 1) else { return nil }
        let period = period(from: start, lastStart: .endOfMonth(containing: start))
        return period.contains(today) ? period : nil
    }

    /// Whether `calendar`'s first month is January: the Gregorian calendar and the ones that
    /// share its months. In the Persian or Hebrew calendar, say, month 1 starts in spring or
    /// autumn, and a "January week" then would be wrong.
    static func hasJanuary(_ calendar: Calendar) -> Bool {
        switch calendar.identifier {
        case .gregorian, .iso8601, .buddhist, .japanese, .republicOfChina: true
        default: false
        }
    }

    /// Debug builds only: a period to try the card out in when it isn't January. It starts with
    /// last month, so that there are always past days to fill in, and can be started through the
    /// end of this one.
    static func previewPeriod(containing today: SimpleDate) -> Period {
        let thisMonth = SimpleDate.startOfMonth(containing: today)
        return period(
            from: .startOfMonth(containing: thisMonth.adding(days: -1)),
            lastStart: .endOfMonth(containing: today)
        )
    }

    private static func period(from start: SimpleDate, lastStart: SimpleDate) -> Period {
        let end = lastStart.adding(days: goal - 1)
        return Period(start: start, lastStart: lastStart, end: end, lastLook: end.adding(days: goal))
    }

    /// The challenge's days so far: the first `goal` days of `period`, none after `today`, that are
    /// full for someone who eats `mealsPerDay` meals. Oldest first.
    static func fullDays(
        _ foods: [ConsumedFood],
        mealsPerDay: MealsPerDay,
        in period: Period,
        through today: SimpleDate
    ) -> [SimpleDate] {
        let last = min(today, period.end)
        let mealTimesByDate = Dictionary(
            grouping: foods.filter { $0.dateLogged >= period.start && $0.dateLogged <= last },
            by: \.dateLogged
        ).mapValues { Set($0.map(\.mealTime)) }

        return mealTimesByDate
            .filter { FullLoggingDay.isComplete(mealTimes: $0.value, mealsPerDay: mealsPerDay) }
            .keys
            .sorted()
            .prefix(goal)
            .map { $0 }
    }

    /// What the Nutrition tab shows for the challenge.
    enum Status: Equatable {
        /// Nothing: it wasn't started in time, it can't be finished any more, or the look has
        /// been used.
        case hidden
        /// Still counting. `isTodayFull` says whether today is one of the `fullDays`.
        case counting(fullDays: Int, isTodayFull: Bool)
        /// All seven days are in and the look can be opened.
        case lookReady
    }

    /// - Parameters:
    ///   - fullDays: The challenge's days so far (see `fullDays`).
    ///   - lookDateRaw: The stored `lookDateKey` value.
    static func status(
        fullDays: [SimpleDate],
        period: Period,
        today: SimpleDate,
        lookDateRaw: Int
    ) -> Status {
        // One look. It can be opened again for the rest of the day it was first opened, in case
        // it was closed by accident, and then it's gone.
        if let lookDate = UInt32(exactly: lookDateRaw), period.contains(lookDate), lookDate != today {
            return .hidden
        }
        guard fullDays.count < goal else { return .lookReady }

        // Past the last day that counts, only a look that's ready is left to show.
        guard today <= period.end else { return .hidden }

        // Once the month is over, only someone who started in it is still in.
        if today > period.lastStart {
            guard let first = fullDays.first, first <= period.lastStart else { return .hidden }
        }

        // A challenge that can't be finished any more isn't worth showing.
        let isTodayFull = fullDays.last == today
        let daysLeft = calendarDays(from: today, to: period.end) + (isTodayFull ? 0 : 1)
        guard goal - fullDays.count <= daysLeft else { return .hidden }

        return .counting(fullDays: fullDays.count, isTodayFull: isTodayFull)
    }

    /// Whole days from one date to another, counted on the calendar so that a clock change in
    /// between can't make it one short.
    private static func calendarDays(from start: SimpleDate, to end: SimpleDate) -> Int {
        guard let startDate = start.toDate(), let endDate = end.toDate() else { return 0 }
        return Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
    }

    /// Where one user stands on a given day.
    struct Progress: Equatable {
        let period: Period
        /// The challenge's days so far, oldest first. The look covers the food logged on them.
        let fullDays: [SimpleDate]
        let status: Status
    }

    /// - Parameter period: The challenge `today` falls in (see `period(containing:)`).
    static func progress(
        _ foods: [ConsumedFood],
        mealsPerDay: MealsPerDay,
        in period: Period,
        today: SimpleDate,
        lookDateRaw: Int
    ) -> Progress {
        let fullDays = fullDays(foods, mealsPerDay: mealsPerDay, in: period, through: today)
        return Progress(
            period: period,
            fullDays: fullDays,
            status: status(fullDays: fullDays, period: period, today: today, lookDateRaw: lookDateRaw)
        )
    }

    // MARK: - Wording

    /// "Your carnivore week", or "Your January week" for a balanced diet or none picked.
    static func title(diet: NutritionDietPreset?) -> String {
        "Your \(FirstDayReminder.dayName(diet) ?? "January") week"
    }

    /// "Day 3 of 7": the day being worked on, or the one just finished once today is full.
    static func dayLabel(fullDays: Int, isTodayFull: Bool) -> String {
        "Day \(min(fullDays + (isTodayFull ? 0 : 1), goal)) of \(goal)"
    }

    /// The line under the progress bar while counting: what today still needs, then the payoff.
    static func caption(fullDays: Int, isTodayFull: Bool, mealsPerDay: MealsPerDay) -> String {
        let payoff = "After day \(goal) you'll see what your week ran short on."
        if isTodayFull {
            return "Day \(fullDays) is in. \(payoff)"
        }
        let ask = switch mealsPerDay {
        case .one: "Log today's meal"
        case .two: "Log both of today's meals"
        case .threeOrMore: "Log breakfast, lunch and dinner today"
        }
        return "\(ask) to finish day \(fullDays + 1). \(payoff)"
    }

    /// Title of the card once all seven days are in: "Your carnivore week is in".
    static func lookReadyTitle(diet: NutritionDietPreset?) -> String {
        "\(title(diet: diet)) is in"
    }

    static let lookReadyCaption = "See what it ran short on."

    // MARK: - Analytics

    /// The day numbers `january_challenge_day` hasn't been sent for yet, lowest first. Every day
    /// number is sent once, so the events add up to a funnel from day 1 to day 7.
    static func unreportedDays(fullDayCount: Int, period: Period, reportedRaw: Int) -> [Int] {
        let reported = reportedRaw / 100 == period.start.year ? reportedRaw % 100 : 0
        guard fullDayCount > reported else { return [] }
        return Array((reported + 1)...fullDayCount)
    }

    /// What to store under `reportedKey` once days up to `fullDayCount` have been sent: the year
    /// and the count together, so next January starts from zero.
    static func reportedRaw(fullDayCount: Int, period: Period) -> Int {
        period.start.year * 100 + fullDayCount
    }
}
