//
//  ReviewRequestTrigger.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 11/6/26.
//

import Foundation

/// When to show Apple's rating prompt: on a full day (see `FullLoggingDay`), once food has been
/// logged on three days, consecutive or not. Someone who has come back twice has had the app's
/// payoff more than once, so the rating reflects real use rather than a first impression.
///
/// It used to wait for a 7-day streak, which almost nobody reached: with day-1 retention near 3%,
/// the last written App Store review was months old.
enum ReviewRequestTrigger {

    static let lastRequestedDateKey = "lastReviewRequestDate"
    /// Set by the old "Are you enjoying the app?" flow once the user reviewed, sent feedback or
    /// chose "Don't ask again". Any of those means don't ask them automatically again.
    static let optedOutKey = "stopPromptingForReviews"

    static let minimumLoggedDays = 3
    /// Apple shows the prompt at most 3 times a year, so asking more often only wastes them.
    static let minimumDaysBetweenRequests = 120

    /// - Parameters:
    ///   - loggedDayCount: Days with food logged so far, today included (see `loggedDayCount`).
    ///   - sawRecapOrPaywallThisSession: Whether the first-day recap or a paywall has been shown
    ///     this visit (see `PromptSession`). A rating request right after a request for money
    ///     reads badly, so it waits for another day.
    static func shouldRequest(
        loggedDayCount: Int,
        isFullLoggingDay: Bool,
        sawRecapOrPaywallThisSession: Bool,
        lastRequestedDate: SimpleDate?,
        hasOptedOut: Bool,
        today: SimpleDate = .today
    ) -> Bool {
        guard !hasOptedOut, !sawRecapOrPaywallThisSession, isFullLoggingDay,
              loggedDayCount >= minimumLoggedDays
        else { return false }
        guard let lastRequestedDate else { return true }
        return lastRequestedDate.daysTo(today) >= minimumDaysBetweenRequests
    }

    /// How many different days have food logged, up to and including `today`.
    static func loggedDayCount(_ foods: [ConsumedFood], through today: SimpleDate = .today) -> Int {
        Set(foods.lazy.map(\.dateLogged).filter { $0 <= today }).count
    }
}

/// Whether the first-day recap or a paywall has been on screen since the app last came back from
/// the background. The rating prompt stays away for the rest of that visit.
@MainActor
enum PromptSession {

    private(set) static var sawRecapOrPaywall = false

    static func recapOrPaywallShown() {
        sawRecapOrPaywall = true
    }

    /// The visit is over. The next time the app is opened counts as a new one.
    static func appEnteredBackground() {
        sawRecapOrPaywall = false
    }
}
