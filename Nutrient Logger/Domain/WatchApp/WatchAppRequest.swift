//
//  WatchAppRequest.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// Something the Apple Watch asks the iPhone to log. The phone writes it, so the food log stays in
/// one place, then sends its new numbers back.
///
/// Shared by the iPhone app and the watch app.
struct WatchAppRequest: Codable, Equatable, Sendable, Identifiable {

    enum Action: Codable, Equatable, Sendable {
        case logWater(grams: Double)
        /// Every usual food for the meal, at its usual amount. `mealTime` is the meal time's
        /// stored name, e.g. "Breakfast".
        case logUsualMeal(mealTime: String)
    }

    /// Lets the phone log a request once, even if it arrives twice.
    var id: UUID
    /// The day to log it on: the watch's today when it was asked.
    var day: SimpleDate
    var action: Action

    init(id: UUID = UUID(), day: SimpleDate, action: Action) {
        self.id = id
        self.day = day
        self.action = action
    }

    // MARK: - Sending

    /// The key the request travels under in WatchConnectivity dictionaries.
    static let transferKey = "watchAppRequest"

    func dictionary() -> [String: Any] {
        guard let data = try? JSONEncoder().encode(self) else { return [:] }
        return [Self.transferKey: data]
    }

    /// The request in a WatchConnectivity dictionary, or nil when there's none or it can't be read.
    static func from(_ dictionary: [String: Any]) -> WatchAppRequest? {
        guard let data = dictionary[transferKey] as? Data else { return nil }
        return try? JSONDecoder().decode(WatchAppRequest.self, from: data)
    }
}
