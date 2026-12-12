//
//  WatchConnector.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation
import SwiftData
import SwinjectAutoregistration
import WatchConnectivity

/// The iPhone's side of the Apple Watch app, over WatchConnectivity (no server, no iCloud).
/// - Sends today's numbers whenever they change (`DataController.onTodayUpdated`).
/// - Logs what the watch asks for (water, a usual meal), then sends the new numbers back. The
///   watch's `sendMessage` wakes this app in the background if it isn't running.
///
/// Everything here reads the app's services (analytics, the user, the food database), which
/// `AppSetup` registers after launch. The session is ready sooner than that, and a background wake
/// never shows the setup screen, so each callback waits for `AppSetup.ensureSetUp()` first.
/// 4.8 build 107 crashed on launch on iPhones with a paired watch for want of this.
final class WatchConnector: NSObject, WCSessionDelegate {

    static let shared = WatchConnector()

    private let session: WCSession? = WCSession.isSupported() ? .default : nil

    /// The last day sent, which a reply to the watch carries.
    @MainActor private var lastDay: WatchAppDay?

    @MainActor func activate() {
        guard let session, session.delegate == nil else { return }
        session.delegate = self
        session.activate()
    }

    /// Sends the watch today's numbers again, when the app comes to the front.
    @MainActor func appBecameActive() {
        // At launch the app turns active before setup is done; the session's activation sends the
        // day once it is.
        guard AppSetup.isSetUp, let session, session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        DataController.shared.updateDailySummary()
    }

    /// Today's log changed: build the watch's day and send it.
    @MainActor func todayUpdated(aggregator: NutrientDataAggregator) {
        guard AppSetup.isSetUp, let session, session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        let day = WatchAppDaySource.makeDay(aggregator: aggregator, context: DataController.shared.container.mainContext)
        lastDay = day
        let payload = day.dictionary()
        // With a complication on the face this wakes the watch app to refresh it (about 50 a day);
        // the application context is what the watch app reads otherwise.
        if session.isComplicationEnabled, session.remainingComplicationUserInfoTransfers > 0 {
            session.transferCurrentComplicationUserInfo(payload)
        }
        try? session.updateApplicationContext(payload)
    }

    // MARK: - Requests from the watch

    @MainActor private func handle(_ request: WatchAppRequest) {
        let dataController = DataController.shared
        let context = dataController.container.mainContext
        let defaults = UserDefaults.standard
        var handler = WatchAppRequestHandler(
            logWater: { grams, day in
                context.insert(WaterEntry(date: day, amountGrams: grams))
                try? context.save()
            },
            logFoods: { foods, mealTime, day in
                Self.log(foods, at: mealTime, on: day, context: context)
            },
            usuals: { (swinjectContainer~>UserService.self).currentUser.usuals },
            handledRequests: HandledWatchRequests(rawValue: defaults.string(forKey: HandledWatchRequests.appStorageKey) ?? "")
        )
        let outcome = handler.handle(request)
        defaults.set(handler.handledRequests.rawValue, forKey: HandledWatchRequests.appStorageKey)

        let analytics = swinjectContainer~>EngagementAnalytics.self
        switch outcome {
        case .loggedWater:
            analytics.watchLogged(kind: "water", foodCount: 0)
        case .loggedUsualMeal(let foodCount):
            analytics.watchLogged(kind: "usual_meal", foodCount: foodCount)
        case .alreadyHandled, .nothingToLog:
            break
        }
        // Sends the new numbers back, whatever happened, so the watch drops its guess.
        dataController.updateDailySummary()
    }

    /// Logs the foods the way the usuals checklist does: through the same saver as any other log,
    /// so each food logs `food_logged`.
    @MainActor private static func log(_ foods: [UsualFood], at mealTime: MealTime, on day: SimpleDate, context: ModelContext) -> Int {
        let remoteDatabase = swinjectContainer~>RemoteDatabase.self
        let foodSaver = FoodSaver.forConsumedFoods(modelContext: context)
        var count = 0
        for usual in foods {
            guard var food = try? remoteDatabase.getFood(String(usual.fdcId)) else { continue }
            food.dateLogged = day
            food.mealTime = mealTime
            do {
                try foodSaver.saveFoodItem(food, usual.portion)
                count += 1
            } catch {
                print("Failed to log usual food \(usual.fdcId) from the watch: \(error.localizedDescription)")
            }
        }
        try? context.save()
        return count
    }

    // MARK: - WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        Task { @MainActor in await self.watchStateChanged(session) }
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in await self.watchStateChanged(session) }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The user switched to another watch: start a session with it.
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        guard let request = WatchAppRequest.from(message) else {
            replyHandler([:])
            return
        }
        Task { @MainActor in
            await AppSetup.ensureSetUp()
            self.handle(request)
            replyHandler(self.lastDay?.dictionary() ?? [:])
        }
    }

    /// A request the watch queued while the phone was out of reach.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let request = WatchAppRequest.from(userInfo) else { return }
        Task { @MainActor in
            await AppSetup.ensureSetUp()
            self.handle(request)
        }
    }

    @MainActor private func watchStateChanged(_ session: WCSession) async {
        // Most iPhones have no watch, and then there's nothing to do (nor any need to start setup
        // early in a background launch).
        guard session.isPaired else { return }
        await AppSetup.ensureSetUp()
        (swinjectContainer~>EngagementAnalytics.self).watchAppInstalled(session.isWatchAppInstalled)
        if session.isWatchAppInstalled {
            DataController.shared.updateDailySummary()
        }
    }
}
