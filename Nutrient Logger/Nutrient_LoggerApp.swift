//
//  Nutrient_LoggerApp.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/6/25.
//

import SwiftUI
import SwiftData

//TODO: Maybe add MediaView to native ads (like in Dipply)
//TODO: Add colors for background, text, and accent
@main
struct Nutrient_LoggerApp: App {

    @State private var pendingDeepLink: DeepLink?

    init() {
        if DataController.isScreenshots {
            UserDefaults.standard.set(true, forKey: "hasLaunchedAppBefore")
            UserDefaults.standard.set(true, forKey: "hasPromptedForNotifications")
            // Go straight to the app on a fresh simulator; the personalize scene shows onboarding's question.
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
            // The demo day is a full day, which would pop the recap over every scene; the
            // firstDayRecap scene opens it on purpose.
            UserDefaults.standard.set(true, forKey: FirstDayRecapTrigger.hasShownKey)
            // Likewise the rating prompt: the demo log has food on more than three days.
            UserDefaults.standard.set(true, forKey: ReviewRequestTrigger.optedOutKey)
            UserDefaults.standard.set(false, forKey: HealthKitManager.healthSyncEnabledKey)
            UserDefaults.standard.set(72.57, forKey: "weightGoalKg")
            UserDefaults.standard.set(18.0, forKey: "bodyFatGoalPercentage")
        }

        DataController.shared.onNutrientsUpdated = { nutrientTotals, date in
            Task {
                await HealthKitManager.shared.syncNutrients(nutrientTotals, date: date)
            }
        }

        // The Apple Watch app: today's numbers go to the watch after every change, and the watch's
        // logs come back through here, even when the phone app was in the background.
        DataController.shared.onTodayUpdated = { aggregator in
            WatchConnector.shared.todayUpdated(aggregator: aggregator)
        }
        WatchConnector.shared.activate()
        // A new day: the watch and the widget's summary start again from zero.
        NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { _ in
            Task { @MainActor in
                // Before setup the food database isn't registered yet; the app reads today fresh once it is.
                guard AppSetup.isSetUp else { return }
                DataController.shared.updateDailySummary()
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(pendingDeepLink: $pendingDeepLink)
                .onOpenURL { url in
                    pendingDeepLink = DeepLink(url: url)
                }
        }
        .modelContainer(DataController.shared.container)
        .environmentObject(SubscriptionManager(isForScreenshots: DataController.isScreenshots))
        .environmentObject(DataController.shared)
        .environmentObject(CustomFoodDatabase.shared)
    }
}
