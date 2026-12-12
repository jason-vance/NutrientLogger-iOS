//
//  WatchAppRequestHandler.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// Carries out what the Apple Watch asks for: writes the water entry or the usual meal's foods,
/// once per request. The writing itself is passed in, so this can be tested without SwiftData or
/// the food database; `WatchConnector` wires it to the real thing.
struct WatchAppRequestHandler {

    enum Outcome: Equatable {
        case loggedWater
        case loggedUsualMeal(foodCount: Int)
        /// The request was handled before (it arrived twice), so nothing was logged again.
        case alreadyHandled
        /// A usual meal the user no longer has usuals for, or a meal time the phone doesn't know.
        case nothingToLog
    }

    var logWater: (_ grams: Double, _ day: SimpleDate) -> Void
    /// Logs the foods at `mealTime` on `day` and says how many were logged.
    var logFoods: (_ foods: [UsualFood], _ mealTime: MealTime, _ day: SimpleDate) -> Int
    var usuals: () -> [UsualFood]
    var handledRequests: HandledWatchRequests

    mutating func handle(_ request: WatchAppRequest) -> Outcome {
        guard !handledRequests.contains(request.id) else { return .alreadyHandled }
        handledRequests = handledRequests.recording(request.id)

        switch request.action {
        case .logWater(let grams):
            guard grams > 0 else { return .nothingToLog }
            logWater(grams, request.day)
            return .loggedWater
        case .logUsualMeal(let mealTimeName):
            guard let mealTime = MealTime(rawValue: mealTimeName) else { return .nothingToLog }
            let foods = Usuals.foods(for: mealTime, in: usuals())
            guard !foods.isEmpty else { return .nothingToLog }
            let count = logFoods(foods, mealTime, request.day)
            return count > 0 ? .loggedUsualMeal(foodCount: count) : .nothingToLog
        }
    }
}

/// The ids of the last requests the phone handled, so a request the watch sent twice (once
/// directly, once queued) is logged once. Kept as a short list in UserDefaults.
struct HandledWatchRequests: Equatable {

    static let appStorageKey = "handledWatchRequests"
    static let limit = 100

    private(set) var ids: [UUID]

    init(ids: [UUID] = []) {
        self.ids = Array(ids.suffix(Self.limit))
    }

    init(rawValue: String) {
        self.init(ids: rawValue.split(separator: ",").compactMap { UUID(uuidString: String($0)) })
    }

    var rawValue: String { ids.map(\.uuidString).joined(separator: ",") }

    func contains(_ id: UUID) -> Bool { ids.contains(id) }

    func recording(_ id: UUID) -> HandledWatchRequests {
        HandledWatchRequests(ids: ids + [id])
    }
}
