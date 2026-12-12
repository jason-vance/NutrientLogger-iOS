//
//  UsualDayReport.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation

/// What onboarding tells a new user about the usual day they tapped in: the vitamins and minerals
/// it runs short on, estimated from typical portions. The same few gaps carry through the steps
/// after it (the Premium preview, the paywall and the reminder question), so each one is about
/// the user's own day rather than a generic pitch.
struct UsualDayReport: Equatable {

    struct Gap: Equatable, Identifiable {
        /// Nutrient number, e.g. "328" for vitamin D.
        let id: String
        let name: String
        /// Fraction of the daily goal reached, e.g. 0.38 for 38%.
        let percentOfGoal: Double
    }

    static let maxGapsNamed = 3
    /// The paywall headline names fewer, so it stays short above the plans.
    static let maxGapsOnPaywall = 2

    /// Every nutrient under half its goal, lowest first.
    let gaps: [Gap]

    init(gaps: [Gap]) {
        self.gaps = gaps.sorted { $0.percentOfGoal < $1.percentOfGoal }
    }

    /// The gaps the result names, lowest first.
    var namedGaps: [Gap] { Array(gaps.prefix(Self.maxGapsNamed)) }

    var topGap: Gap? { gaps.first }

    private static func names(_ gaps: [Gap]) -> String {
        FirstDayRecap.naturalList(gaps.map { FirstDayRecap.inSentence($0.name) })
    }

    /// "A day like this runs short on vitamin D, calcium and magnesium"
    var headline: String {
        guard !gaps.isEmpty else {
            return "A day like this gets at least half of every vitamin and mineral"
        }
        return "A day like this runs short on \(Self.names(namedGaps))"
    }

    /// "Is vitamin D low every day, or just some days?"
    var previewQuestion: String {
        guard let topGap else { return "Is every day this well covered, or just some days?" }
        return "Is \(FirstDayRecap.inSentence(topGap.name)) low every day, or just some days?"
    }

    /// "Close your vitamin D and calcium gaps". Nil without gaps: the paywall keeps its usual copy.
    var paywallHeadline: String? {
        let shown = Array(gaps.prefix(Self.maxGapsOnPaywall))
        guard !shown.isEmpty else { return nil }
        return "Close your \(Self.names(shown)) gap\(shown.count == 1 ? "" : "s")"
    }

    /// The reminder question's explanation, tied to the biggest gap when there is one.
    var reminderText: String {
        guard let topGap else {
            return "A gentle daily nudge to log your meals, plus a heads up before you lose a streak. No spam, ever."
        }
        return "A gentle daily nudge to log your meals, so you can see how your \(FirstDayRecap.inSentence(topGap.name)) really does. No spam, ever."
    }
}
