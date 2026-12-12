//
//  MockNutrientLoggerAnalytics.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/9/25.
//

import Foundation

class MockSubscriptionAnalytics: SubscriptionAnalytics {
    func paywallShown(trigger: PaywallTrigger) {}
    func paywallDismissed(trigger: PaywallTrigger) {}
    func subscriptionPurchaseStarted(productId: String) {}
    func subscriptionPurchaseCompleted(productId: String, isTrial: Bool) {}
    func subscriptionPurchaseCancelled(productId: String) {}
    func subscriptionPurchaseFailed(productId: String, error: Error) {}
    func subscriptionRestored() {}
    func subscriptionTrialConverted() {}
    func subscriptionLapsed() {}
}

class MockPremiumAnalytics: PremiumAnalytics {
    func premiumFeatureTapped(feature: String) {}
}

class MockEngagementAnalytics: EngagementAnalytics {
    func screenViewed(screenName: String) {}
    func onboardingStepViewed(stepName: String, stepIndex: Int) {}
    func onboardingStepCompleted(stepName: String, stepIndex: Int, secondsOnStep: Int) {}
    func onboardingStepBack(stepName: String, stepIndex: Int) {}
    func onboardingPersonalizationSelected(diet: String, concern: String) {}
    func onboardingUsualDayBuilt(foodCount: Int, gapCount: Int) {}
    func onboardingPersonalResultShown(gapCount: Int) {}
    func usualsLogged(foodCount: Int, editedCount: Int) {}
    func usualDayEdited(foodCount: Int) {}
    func supplementsLogged(count: Int) {}
    func supplementCreated() {}
    func watchLogged(kind: String, foodCount: Int) {}
    func watchAppInstalled(_ isInstalled: Bool) {}
    func settingsPersonalizationUpdated(diet: String, concern: String) {}
    func mealsPerDaySelected(_ mealsPerDay: Int, source: String) {}
    func onboardingCompleted(totalSeconds: Int, diet: String, concern: String, subscribed: Bool) {}
    func customFoodCreated() {}
    func customFoodEdited() {}
    func customFoodDeleted() {}
    func goalSet(goalName: String) {}
    func streakMilestoneReached(days: Int) {}
    func reviewRequested(streakDays: Int, loggedDays: Int) {}
    func notificationPermissionResult(_ result: NotificationPermissionResult) {}
    func searchReturnedNoResults(query: String) {}
    func searchCorrected(query: String, correctedQuery: String) {}
    func searchSplit(query: String, parts: [String]) {}
    func mealRepeated(foodCount: Int, daysBack: Int) {}
    func firstFullDayLogged(minutesSinceOnboarding: Int?, dayNumber: Int?, foodCount: Int, completedBy: String) {}
    func searchResultPicked(query: String, position: Int, resultCount: Int) {}
    func customFoodEntryOpened(source: String) {}
    func firstDayRecapShown(lowCount: Int, unnamedCount: Int, isSubscribed: Bool, usedReferenceAge: Bool) {}
    func firstDayRecapAction(action: String) {}
    func januaryChallengeDayCompleted(day: Int) {}
    func januaryChallengeLookOpened(isSubscribed: Bool) {}
    func searchLogOpened(foodCount: Int) {}
    func searchLogFoodChanged(action: String) {}
    func barcodeScanInitiated() {}
    func barcodeScanCompleted(found: Bool) {}
    func barcodeFallbackTaken(path: String) {}
    func healthSyncEnabled() {}
    func healthSyncDisabled() {}
    func weightLogged() {}
    func weightDeleted() {}
    func trendNutrientViewed(nutrientName: String) {}
    func dataExported(foodCount: Int) {}
}

class MockNutrientLoggerAnalytics: NutrientLoggerAnalytics {
    func foodSearched(_ query: String) {
    }
    
    func unableToLeaveFeedback() {
    }
    
    func feedbackLeft() {
    }
    
    func nutrientNotMapped(_ nutrient: Nutrient) {
    }
    
    func errorLoadingDashboardNutrientData(_ error: any Error) {
    }
    
    func errorLoadingFoodDetails(_ error: any Error) {
    }
    
    func errorDeletingFood(_ error: any Error) {
    }
    
    func errorLoadingFoodPortions(_ error: any Error) {
    }
    
    func couldntAccessNutrientLibrary() {
    }
}
