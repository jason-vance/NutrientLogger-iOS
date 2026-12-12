//
//  WatchAppDayStore.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// What the Apple Watch shows: the phone's latest day, plus the logs sent from the watch that the
/// phone hasn't confirmed yet. Pure, so it can be tested; `WatchAppDayStore` saves it.
struct WatchAppDayState: Codable, Equatable {

    var phoneDay: WatchAppDay?
    /// Sent from the watch, not yet in a day from the phone, oldest first.
    var pendingRequests: [WatchAppRequest] = []

    /// The day to show on `today`: the phone's numbers (zero if they're from another day) with the
    /// watch's unconfirmed logs on top. Nil until the phone has sent a day.
    func display(on today: SimpleDate) -> WatchAppDay? {
        guard let phoneDay else { return nil }
        let handled = Set(phoneDay.handledRequestIds)
        return pendingRequests
            .filter { $0.day == today && !handled.contains($0.id) }
            .reduce(phoneDay.showing(today)) { $0.applying($1) }
    }

    /// Takes a day from the phone, unless it's older than the one already here. Logs the day
    /// includes stop being pending. Returns whether the day was taken.
    mutating func receive(_ day: WatchAppDay) -> Bool {
        if let phoneDay, day.sentAt < phoneDay.sentAt { return false }
        phoneDay = day
        let handled = Set(day.handledRequestIds)
        pendingRequests.removeAll { handled.contains($0.id) || $0.day < day.day }
        return true
    }

    /// A log sent from the watch, shown right away.
    mutating func add(_ request: WatchAppRequest) {
        pendingRequests.append(request)
        // A phone that's away for days shouldn't leave the watch with an endless list.
        if pendingRequests.count > Self.pendingLimit {
            pendingRequests.removeFirst(pendingRequests.count - Self.pendingLimit)
        }
    }

    static let pendingLimit = 50

    /// A complication's timeline: what to show now, and zero from the next midnight on, so a face
    /// never shows yesterday's numbers as today's.
    func timeline(from now: Date) -> [(date: Date, day: WatchAppDay?)] {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86_400)
        let midnight = calendar.startOfDay(for: tomorrow)
        return [now, midnight].map { date in
            (date, SimpleDate(date: date).flatMap { display(on: $0) })
        }
    }
}

/// Saves the watch's `WatchAppDayState` in the watch's App Group, where the complications read it.
struct WatchAppDayStore {

    static let appGroup = "group.com.jasonsapps.NutrientLogger"
    private static let stateKey = "watchAppDayState"

    let defaults: UserDefaults

    init(defaults: UserDefaults = UserDefaults(suiteName: WatchAppDayStore.appGroup) ?? .standard) {
        self.defaults = defaults
    }

    func load() -> WatchAppDayState {
        guard let data = defaults.data(forKey: Self.stateKey),
              let state = try? JSONDecoder().decode(WatchAppDayState.self, from: data) else {
            return WatchAppDayState()
        }
        return state
    }

    func save(_ state: WatchAppDayState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.stateKey)
    }
}
