//
//  BodyChartWindow.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// The Body tab charts' range menu. Stored in `bodyChartPeriod`, which also read "1M", "3M", "6M"
/// and "12M" before 4.8; "12M" now reads as a year.
enum BodyChartRange: String, CaseIterable, Identifiable {
    case oneWeek = "1W"
    case oneMonth = "1M"
    case threeMonths = "3M"
    case sixMonths = "6M"
    case oneYear = "1Y"
    case all = "All"
    case custom = "Custom"
    case sinceGoalStart = "SinceGoalStart"

    static let appStorageKey = "bodyChartPeriod"
    /// The custom range's first and last days, as `SimpleDate` raw values (0 for none).
    static let customStartKey = "bodyChartCustomStart"
    static let customEndKey = "bodyChartCustomEnd"

    var id: String { rawValue }

    init(storedValue: String) {
        self = storedValue == "12M" ? .oneYear : BodyChartRange(rawValue: storedValue) ?? .oneMonth
    }

    /// For the menu.
    var title: String {
        switch self {
        case .oneWeek: return "1 Week"
        case .oneMonth: return "1 Month"
        case .threeMonths: return "3 Months"
        case .sixMonths: return "6 Months"
        case .oneYear: return "1 Year"
        case .all: return "All Time"
        case .custom: return "Custom"
        case .sinceGoalStart: return "Since Goal Start"
        }
    }

    /// The fixed ranges, shortest first. Custom and Since Goal Start come after.
    static let fixed: [BodyChartRange] = [.oneWeek, .oneMonth, .threeMonths, .sixMonths, .oneYear, .all]
}

/// The dates a Body chart shows. The chart holds every reading; the window is the part on screen,
/// which the user pans and pinches within the chart's domain, from a week up to everything.
struct BodyChartWindow: Equatable {

    var start: Date
    var end: Date

    var length: TimeInterval { end.timeIntervalSince(start) }

    static let day: TimeInterval = 86_400
    /// The closest a pinch zooms in.
    static let shortest: TimeInterval = 7 * day

    /// A window from the start of `first` to the end of `last`. Each reading sits at the start of
    /// its day, so the window runs half a day past each end to keep the first and last points in
    /// view.
    init(first: SimpleDate, last: SimpleDate) {
        let firstDay = first.toDate() ?? .now
        let lastDay = last.toDate() ?? .now
        start = firstDay.addingTimeInterval(-Self.day / 2)
        end = max(lastDay, firstDay).addingTimeInterval(Self.day / 2)
    }

    init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    /// The window a range shows, ending today, or at the goal deadline when it's later so the
    /// path to the goal shows.
    /// - Parameters:
    ///   - earliest: the first reading of any chart, for All Time.
    ///   - customStart/customEnd: the custom range's days.
    ///   - goalStart: the goal's start day, for Since Goal Start.
    ///   - deadline: the goal deadline, when a goal line shows.
    static func forRange(
        _ range: BodyChartRange,
        today: SimpleDate,
        earliest: SimpleDate? = nil,
        customStart: SimpleDate? = nil,
        customEnd: SimpleDate? = nil,
        goalStart: SimpleDate? = nil,
        deadline: SimpleDate? = nil
    ) -> BodyChartWindow {
        let oneMonthBack = today.adding(months: -1)
        let first: SimpleDate
        var last = today
        switch range {
        case .oneWeek: first = today.adding(days: -6)
        case .oneMonth: first = oneMonthBack
        case .threeMonths: first = today.adding(months: -3)
        case .sixMonths: first = today.adding(months: -6)
        case .oneYear: first = today.adding(years: -1)
        case .all: first = min(earliest ?? oneMonthBack, today.adding(days: -6))
        case .custom:
            guard let customStart, let customEnd, customStart <= customEnd else {
                return forRange(.oneMonth, today: today, deadline: deadline)
            }
            return BodyChartWindow(first: customStart, last: max(customEnd, customStart.adding(days: 6)))
        case .sinceGoalStart:
            guard let goalStart, goalStart <= today else {
                return forRange(.oneMonth, today: today, deadline: deadline)
            }
            first = min(goalStart, today.adding(days: -6))
        }
        if let deadline, deadline > last { last = deadline }
        return BodyChartWindow(first: first, last: last)
    }

    /// Everything a chart can pan over: the window, every reading, and the deadline.
    func domain(readings: [SimpleDate], deadline: SimpleDate? = nil) -> BodyChartWindow {
        let days = readings + [deadline].compactMap { $0 }
        guard let first = days.min(), let last = days.max() else { return self }
        let extent = BodyChartWindow(first: first, last: last)
        return BodyChartWindow(start: min(start, extent.start), end: max(end, extent.end))
    }

    /// This window kept inside `domain`, its length unchanged where it fits.
    func clamped(to domain: BodyChartWindow) -> BodyChartWindow {
        let length = min(self.length, domain.length)
        var start = max(self.start, domain.start)
        if start.addingTimeInterval(length) > domain.end {
            start = domain.end.addingTimeInterval(-length)
        }
        return BodyChartWindow(start: start, end: start.addingTimeInterval(length))
    }

    /// A pinch: `scale` above 1 zooms in. Keeps the middle where it is, shows between a week and
    /// the whole domain, and stays inside it.
    func zoomed(by scale: Double, within domain: BodyChartWindow) -> BodyChartWindow {
        guard scale > 0 else { return self }
        let longest = max(domain.length, Self.shortest)
        let length = min(max(length / scale, Self.shortest), longest)
        let middle = start.addingTimeInterval(self.length / 2)
        let zoomed = BodyChartWindow(start: middle.addingTimeInterval(-length / 2), end: middle.addingTimeInterval(length / 2))
        return domain.length >= Self.shortest ? zoomed.clamped(to: domain) : zoomed
    }

    func contains(_ day: SimpleDate) -> Bool {
        guard let date = day.toDate() else { return false }
        return date >= start && date <= end
    }

    // MARK: - Values

    /// How far the value axis reaches past the readings and goal.
    enum ValuePadding: Equatable {
        /// A share of the value: weight 0.02 (2%), waist 0.03.
        case proportional(Double)
        /// A fixed amount, never below zero: body fat 2 points.
        case points(Double)
    }

    /// The value axis for `values` (the readings on screen) and the goal line, or `empty` when
    /// there's neither.
    static func valueDomain(values: [Double], goal: Double?, padding: ValuePadding, empty: ClosedRange<Double>) -> ClosedRange<Double> {
        let all = values + [goal].compactMap { $0 }
        guard let low = all.min(), let high = all.max() else { return empty }
        switch padding {
        case .proportional(let share):
            let lower = low * (1 - share)
            let upper = high * (1 + share)
            return lower < upper ? lower...upper : (low - 1)...(high + 1)
        case .points(let points):
            return max(low - points, 0)...(high + points)
        }
    }
}

/// How far a body metric has come since the goal's start date, toward its goal.
struct BodyGoalProgress: Equatable {

    /// The day the user's body goals started, a `SimpleDate` raw value (0 for none). One date for
    /// every goal, like the deadline.
    static let goalStartKey = "bodyGoalStartDate"

    var startValue: Double
    var currentValue: Double
    var goal: Double

    /// Start is the first reading on or after `startDate`, current the newest reading. Nil
    /// without a reading since the start.
    init?(readings: [(date: SimpleDate, value: Double)], startDate: SimpleDate, goal: Double) {
        let sorted = readings.sorted { $0.date < $1.date }
        guard goal > 0,
              let start = sorted.first(where: { $0.date >= startDate }),
              let current = sorted.last else { return nil }
        self.init(startValue: start.value, currentValue: current.value, goal: goal)
    }

    init(startValue: Double, currentValue: Double, goal: Double) {
        self.startValue = startValue
        self.currentValue = currentValue
        self.goal = goal
    }

    var change: Double { currentValue - startValue }
    var needed: Double { goal - startValue }

    /// 0.42 when 42% of the way there; nil when the start was already the goal.
    var fraction: Double? {
        abs(needed) < 0.000_1 ? nil : change / needed
    }

    /// "Down 4.2 of 10 lbs since Nov 1 (42%)", "Up 0.5 lbs since Nov 1" when it moved away from
    /// the goal, or nil when the start was already the goal.
    func summary(unit: String, since: String) -> String? {
        guard let fraction else { return nil }
        let amount = { (value: Double) -> String in
            let number = abs(value).formatted(maxDigits: 1)
            return unit == "%" ? "\(number)%" : "\(number) \(unit)"
        }
        if abs(change) < 0.05 {
            return "No change since \(since)"
        }
        let direction = change < 0 ? "Down" : "Up"
        guard fraction > 0 else {
            return "\(direction) \(amount(change)) since \(since)"
        }
        let percent = Int((fraction * 100).rounded())
        return "\(direction) \(abs(change).formatted(maxDigits: 1)) of \(amount(needed)) since \(since) (\(percent)%)"
    }
}
