//
//  NutrientLoggerAnalytics.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/7/25.
//

import Foundation
import UIKit

protocol AnalyticsEngine {
    var eventSearch: String { get }
    var parameterSearchTerm: String { get }

    func log(event: String)
    func log(event: String, parameters: [String:Any])
    /// Attaches a value to every later event from this user, for segmenting (nil clears it).
    func setUserProperty(_ value: String?, forName name: String)
}


// MARK: - Subscription Funnel

enum PaywallTrigger: String {
    case smartPaywall = "smart_paywall"
    case deepLink = "deep_link"
    case micronutrientGoals = "micronutrient_goals"
    case trendCharts = "trend_charts"
    case healthSync = "health_sync"
    case weightGoal = "weight_goal"
    case profileUpsell = "profile_upsell"
    case csvExport = "csv_export"
    case weeklyNutrientWatch = "weekly_nutrient_watch"
    case firstDayRecap = "first_day_recap"
    /// The look at the end of the January challenge (see `JanuaryChallenge`).
    case januaryChallenge = "january_challenge"
    /// The last step of onboarding, kept apart from the in-app smart paywall.
    case onboarding = "onboarding"
}

protocol SubscriptionAnalytics {
    func paywallShown(trigger: PaywallTrigger)
    func paywallDismissed(trigger: PaywallTrigger)
    func subscriptionPurchaseStarted(productId: String)
    func subscriptionPurchaseCompleted(productId: String, isTrial: Bool)
    func subscriptionPurchaseCancelled(productId: String)
    func subscriptionPurchaseFailed(productId: String, error: Error)
    func subscriptionRestored()
    func subscriptionTrialConverted()
    func subscriptionLapsed()
}


// MARK: - Feature Engagement & Retention

enum NotificationPermissionResult: String {
    case granted
    case denied
    case dismissed
}

protocol EngagementAnalytics {
    func screenViewed(screenName: String)
    func onboardingStepViewed(stepName: String, stepIndex: Int)
    func onboardingStepCompleted(stepName: String, stepIndex: Int, secondsOnStep: Int)
    func onboardingStepBack(stepName: String, stepIndex: Int)
    func onboardingPersonalizationSelected(diet: String, concern: String)
    func onboardingUsualDayBuilt(foodCount: Int, gapCount: Int)
    func onboardingPersonalResultShown(gapCount: Int)
    func usualsLogged(foodCount: Int, editedCount: Int)
    func usualDayEdited(foodCount: Int)
    func supplementsLogged(count: Int)
    func supplementCreated()
    func watchLogged(kind: String, foodCount: Int)
    func watchAppInstalled(_ isInstalled: Bool)
    func settingsPersonalizationUpdated(diet: String, concern: String)
    func mealsPerDaySelected(_ mealsPerDay: Int, source: String)
    func onboardingCompleted(totalSeconds: Int, diet: String, concern: String, subscribed: Bool)
    func customFoodCreated()
    func customFoodEdited()
    func customFoodDeleted()
    func goalSet(goalName: String)
    func streakMilestoneReached(days: Int)
    func reviewRequested(streakDays: Int, loggedDays: Int)
    func notificationPermissionResult(_ result: NotificationPermissionResult)
    func searchReturnedNoResults(query: String)
    func searchCorrected(query: String, correctedQuery: String)
    func searchSplit(query: String, parts: [String])
    func mealRepeated(foodCount: Int, daysBack: Int)
    func firstFullDayLogged(minutesSinceOnboarding: Int?, dayNumber: Int?, foodCount: Int, completedBy: String)
    func searchResultPicked(query: String, position: Int, resultCount: Int)
    func customFoodEntryOpened(source: String)
    func firstDayRecapShown(lowCount: Int, unnamedCount: Int, isSubscribed: Bool, usedReferenceAge: Bool)
    func firstDayRecapAction(action: String)
    func januaryChallengeDayCompleted(day: Int)
    func januaryChallengeLookOpened(isSubscribed: Bool)
    func searchLogOpened(foodCount: Int)
    func searchLogFoodChanged(action: String)
    func barcodeScanInitiated()
    func barcodeScanCompleted(found: Bool)
    func barcodeFallbackTaken(path: String)
    func healthSyncEnabled()
    func healthSyncDisabled()
    func weightLogged()
    func weightDeleted()
    func trendNutrientViewed(nutrientName: String)
    func dataExported(foodCount: Int)
}


protocol UserProfileAnalytics {
    func userSetGender(_ gender: Gender)
    func userSetBirthdate(_ birthdate: Date)
}

protocol UserMealsAnalytics {
    func loadMenuFailed(_ error: Error)
    func mealCreated()
    func mealCreationFailed(_ error: Error)
    func mealRenamed()
    func mealRenamingFailed(_ error: Error)
    func mealDeleted()
    func mealDeletingFailed(_ error: Error)
}

//TODO: Make sure these are being used
protocol UserMealAnalytics {
    func loadMealFailed(_ error: Error)
    func foodAddedToMeal(_ food: FoodItem)
    func addFoodToMealFailed(_ food: FoodItem)
    func foodDeletedFromMeal()
    func deletingFoodFromMealFailed(_ error: Error)
}

protocol PremiumAnalytics {
    func premiumFeatureTapped(feature: String)
}

protocol ConsumedFoodSaverAnalytics {
    func foodLogged(_ food: FoodItem)
    func foodLogFailed(_ food: FoodItem)
}

protocol NutrientLoggerAnalytics {
    func foodSearched(_ query: String)
    func unableToLeaveFeedback()
    func feedbackLeft()
    func nutrientNotMapped(_ nutrient: Nutrient)
    func errorLoadingDashboardNutrientData(_ error: Error)
    func errorLoadingFoodDetails(_ error: Error)
    func errorDeletingFood(_ error: Error)
    func errorLoadingFoodPortions(_ error: Error)
    func couldntAccessNutrientLibrary()
}

class DefaultAnalytics: NutrientLoggerAnalytics, UserProfileAnalytics, UserMealsAnalytics, UserMealAnalytics, ConsumedFoodSaverAnalytics, SubscriptionAnalytics, EngagementAnalytics, PremiumAnalytics {
    private let maxLength = 100

    private let eventFoodLogFailed = "food_log_failed"
    private let eventFoodLogged = "food_logged"

    private let eventUnableToLeaveFeedback = "unable_to_leave_feedback"
    private let eventFeedbackLeft = "feedback_left"

    private let eventNutrientNotMapped = "nutrient_not_mapped"
    private let parameterNutrientFdcNumber = "nutrient_fdc_number"
    private let parameterNutrientName = "nutrient_name"

    private let eventErrorLoadingDashboardNutrientData = "error_loading_dashboard_nutrient_data"
    private let eventErrorLoadingFoodDetails = "error_loading_food_details"
    private let eventErrorDeletingFood = "error_deleting_food"
    private let eventErrorLoadingFoodPortions = "error_loading_food_portions"
    private let parameterErrorMessage = "error_message"

    private let eventCouldntAccessNutrientLibrary = "couldnt_access_nutrient_library"

    private let eventLoadMenuFailed = "event_load_menu_failed"
    private let eventMealCreated = "event_meal_created"
    private let eventMealCreationFailed = "event_meal_creation_failed"
    private let eventLoadMealFailed = "event_load_meal_failed"
    private let eventFoodAddedToMeal = "event_food_added_to_meal"
    private let eventAddFoodtoMealFailed = "event_add_food_to_meal_failed"
    private let eventMealRenamingFailed = "event_meal_renaming_failed"
    private let eventMealRenamed = "event_meal_renamed"
    private let eventMealDeleted = "event_meal_deleted"
    private let eventMealDeletingFailed = "event_meal_deleting_failed"
    private let eventFoodDeletedFromMeal = "event_food_deleted_from_meal"
    private let eventDeletingFoodFromMealFailed = "event_deleting_food_from_meal_failed"

    private let eventUserSetGender = "event_user_set_gender"
    private let eventUserSetBirthdate = "event_user_set_birthdate"

    let analytics: AnalyticsEngine
    
    public init(analyticsEngine: AnalyticsEngine) {
        analytics = analyticsEngine
    }

    private func addExceptionToDictionary(_ e: Error, _ dict: inout [String:Any]) {
        let msg = e.localizedDescription.prefix(maxLength)
        dict[parameterErrorMessage] = msg
    }

    public func foodSearched(_ query: String) {
        analytics.log(event: analytics.eventSearch, parameters: [ analytics.parameterSearchTerm: query ])
    }

    public func foodLogged(_ food: FoodItem) {
        analytics.log(event: eventFoodLogged)
        recordTimeToFirstLogIfNeeded()
    }

    // MARK: - Time to First Log

    private let keyOnboardingCompletedAt = "onboardingCompletedAt"
    private let keyHasLoggedFirstFood = "hasLoggedFirstFood"
    private let eventTimeToFirstLog = "time_to_first_log"
    private let parameterSeconds = "seconds"

    // Only fires for users who completed the current onboarding flow (which stamps
    // onboardingCompletedAt), so migrated/existing users don't skew the metric.
    private func recordTimeToFirstLogIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: keyHasLoggedFirstFood) else { return }
        defaults.set(true, forKey: keyHasLoggedFirstFood)

        let onboardingCompletedAt = defaults.double(forKey: keyOnboardingCompletedAt)
        guard onboardingCompletedAt > 0 else { return }

        let seconds = Date.now.timeIntervalSince1970 - onboardingCompletedAt
        analytics.log(event: eventTimeToFirstLog, parameters: [parameterSeconds: seconds])
    }

    public func foodLogFailed(_ food: FoodItem) {
        analytics.log(event: eventFoodLogFailed)
    }

    public func unableToLeaveFeedback() {
        analytics.log(event: eventUnableToLeaveFeedback)
    }

    public func feedbackLeft() {
        analytics.log(event: eventFeedbackLeft)
    }

    public func nutrientNotMapped(_ nutrient: Nutrient) {
        var dict = [String:Any]()

        dict[parameterNutrientFdcNumber] = nutrient.fdcNumber
        dict[parameterNutrientName] = nutrient.name

        analytics.log(event: eventNutrientNotMapped, parameters: dict)
    }

    public func errorLoadingDashboardNutrientData(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventErrorLoadingDashboardNutrientData, parameters: dict)
    }

    public func errorLoadingFoodDetails(_ e: Error)  {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventErrorLoadingFoodDetails, parameters: dict)
    }

    public func errorDeletingFood(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventErrorDeletingFood, parameters: dict)
    }

    public func errorLoadingFoodPortions(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventErrorLoadingFoodPortions, parameters: dict)
    }

    public func couldntAccessNutrientLibrary() {
        analytics.log(event: eventCouldntAccessNutrientLibrary)
    }
    
    public func loadMenuFailed(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventLoadMenuFailed, parameters: dict)
    }

    public func mealCreated() {
        analytics.log(event: eventMealCreated)
    }
    
    public func mealCreationFailed(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventMealCreationFailed, parameters: dict)
    }
    
    public func loadMealFailed(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventLoadMealFailed, parameters: dict)
    }

    public func foodAddedToMeal(_ food: FoodItem) {
        analytics.log(event: eventFoodAddedToMeal)
    }

    public func addFoodToMealFailed(_ food: FoodItem) {
        analytics.log(event: eventAddFoodtoMealFailed)
    }

    public func mealRenamingFailed(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventMealRenamingFailed, parameters: dict)
    }

    public func mealRenamed() {
        analytics.log(event: eventMealRenamed)
    }

    public func mealDeleted() {
        analytics.log(event: eventMealDeleted)
    }

    public func mealDeletingFailed(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventMealDeletingFailed, parameters: dict)
    }

    public func foodDeletedFromMeal() {
        analytics.log(event: eventFoodDeletedFromMeal)
    }

    public func deletingFoodFromMealFailed(_ e: Error) {
        var dict = [String:Any]()
        addExceptionToDictionary(e, &dict)
        analytics.log(event: eventDeletingFoodFromMealFailed, parameters: dict)
    }

    public func userSetGender(_ gender: Gender) {
        analytics.log(event: eventUserSetGender)
    }

    public func userSetBirthdate(_ birthdate: Date) {
        analytics.log(event: eventUserSetBirthdate)
    }

    // MARK: - Subscription Funnel

    private let eventPaywallShown = "paywall_shown"
    private let eventPaywallDismissed = "paywall_dismissed"
    private let eventSubscriptionPurchaseStarted = "subscription_purchase_started"
    private let eventSubscriptionPurchaseCompleted = "subscription_purchase_completed"
    private let eventSubscriptionPurchaseCancelled = "subscription_purchase_cancelled"
    private let eventSubscriptionPurchaseFailed = "subscription_purchase_failed"
    private let eventSubscriptionRestored = "subscription_restored"
    private let eventSubscriptionTrialConverted = "subscription_trial_converted"
    private let eventSubscriptionLapsed = "subscription_lapsed"
    private let parameterTrigger = "trigger"
    private let parameterProductId = "product_id"
    private let parameterIsTrial = "is_trial"

    public func paywallShown(trigger: PaywallTrigger) {
        analytics.log(event: eventPaywallShown, parameters: [parameterTrigger: trigger.rawValue])
    }

    public func paywallDismissed(trigger: PaywallTrigger) {
        analytics.log(event: eventPaywallDismissed, parameters: [parameterTrigger: trigger.rawValue])
    }

    public func subscriptionPurchaseStarted(productId: String) {
        analytics.log(event: eventSubscriptionPurchaseStarted, parameters: [parameterProductId: productId])
    }

    public func subscriptionPurchaseCompleted(productId: String, isTrial: Bool) {
        analytics.log(event: eventSubscriptionPurchaseCompleted, parameters: [
            parameterProductId: productId,
            parameterIsTrial: isTrial,
        ])
    }

    public func subscriptionPurchaseCancelled(productId: String) {
        analytics.log(event: eventSubscriptionPurchaseCancelled, parameters: [parameterProductId: productId])
    }

    public func subscriptionPurchaseFailed(productId: String, error: Error) {
        var dict: [String: Any] = [parameterProductId: productId]
        addExceptionToDictionary(error, &dict)
        analytics.log(event: eventSubscriptionPurchaseFailed, parameters: dict)
    }

    public func subscriptionRestored() {
        analytics.log(event: eventSubscriptionRestored)
    }

    public func subscriptionTrialConverted() {
        analytics.log(event: eventSubscriptionTrialConverted)
    }

    public func subscriptionLapsed() {
        analytics.log(event: eventSubscriptionLapsed)
    }

    // MARK: - Feature Engagement & Retention

    private let eventScreenViewed = "screen_viewed"
    private let parameterScreenName = "screen_name"

    private let eventCustomFoodCreated = "custom_food_created"
    private let eventCustomFoodEdited = "custom_food_edited"
    private let eventCustomFoodDeleted = "custom_food_deleted"
    private let eventGoalSet = "goal_set"
    private let eventStreakMilestoneReached = "streak_milestone_reached"
    private let eventReviewRequested = "review_requested"
    private let eventNotificationPermissionResult = "notification_permission_result"
    private let eventSearchNoResults = "search_no_results"
    private let eventSearchCorrected = "search_corrected"
    private let eventSearchSplit = "search_split"
    private let eventMealRepeated = "meal_repeated"
    private let eventFirstFullDayLogged = "first_full_day_logged"
    private let eventSearchResultPicked = "search_result_picked"
    private let parameterPosition = "position"
    private let parameterResultCount = "result_count"
    private let eventCustomFoodEntryOpened = "custom_food_entry_opened"
    private let parameterCorrectedQuery = "corrected_query"
    private let parameterSearchParts = "search_parts"
    private let parameterSource = "source"
    private let parameterGoalName = "goal_name"
    private let parameterStreakDays = "streak_days"
    private let parameterLoggedDays = "logged_days"
    private let parameterResult = "result"

    public func screenViewed(screenName: String) {
        analytics.log(event: eventScreenViewed, parameters: [parameterScreenName: screenName])
    }

    private let eventOnboardingStepViewed = "onboarding_step_viewed"
    private let eventOnboardingPersonalizationSelected = "onboarding_personalization_selected"
    private let eventOnboardingUsualDayBuilt = "onboarding_usual_day_built"
    private let eventOnboardingPersonalResultShown = "onboarding_personal_result_shown"
    private let parameterGapCount = "gap_count"
    private let eventUsualsLogged = "usuals_logged"
    private let eventUsualDayEdited = "usual_day_edited"
    private let parameterEditedCount = "edited_count"
    private let eventSupplementsLogged = "supplements_logged"
    private let eventSupplementCreated = "supplement_created"
    private let parameterSupplementCount = "supplement_count"
    private let eventWatchLogged = "watch_logged"
    private let parameterKind = "kind"
    private let userPropertyWatchAppInstalled = "watch_app_installed"
    private let eventSettingsPersonalizationUpdated = "settings_personalization_updated"
    private let eventOnboardingCompleted = "onboarding_completed"
    private let eventOnboardingStepCompleted = "onboarding_step_completed"
    private let eventOnboardingStepBack = "onboarding_step_back"
    private let parameterSecondsOnStep = "seconds_on_step"
    private let parameterTotalSeconds = "total_seconds"
    private let parameterSubscribed = "subscribed"
    private let userPropertyDiet = "diet"
    private let userPropertyFocus = "nutrition_focus"
    private let eventMealsPerDaySelected = "meals_per_day_selected"
    private let userPropertyMealsPerDay = "meals_per_day"
    private let parameterMealsPerDay = "meals_per_day"
    private let parameterStepName = "step_name"
    private let parameterStepIndex = "step_index"
    private let parameterDiet = "diet"
    private let parameterConcern = "concern"

    public func onboardingStepViewed(stepName: String, stepIndex: Int) {
        analytics.log(event: eventOnboardingStepViewed, parameters: [
            parameterStepName: stepName,
            parameterStepIndex: stepIndex,
        ])
    }

    public func onboardingStepCompleted(stepName: String, stepIndex: Int, secondsOnStep: Int) {
        analytics.log(event: eventOnboardingStepCompleted, parameters: [
            parameterStepName: stepName,
            parameterStepIndex: stepIndex,
            parameterSecondsOnStep: secondsOnStep,
        ])
    }

    public func onboardingStepBack(stepName: String, stepIndex: Int) {
        analytics.log(event: eventOnboardingStepBack, parameters: [
            parameterStepName: stepName,
            parameterStepIndex: stepIndex,
        ])
    }

    public func onboardingPersonalizationSelected(diet: String, concern: String) {
        analytics.log(event: eventOnboardingPersonalizationSelected, parameters: [
            parameterDiet: diet,
            parameterConcern: concern,
        ])
        setPersonalizationUserProperties(diet: diet, concern: concern)
    }

    /// So trial starts, purchases and retention can be split by diet and focus.
    private func setPersonalizationUserProperties(diet: String, concern: String) {
        analytics.setUserProperty(diet, forName: userPropertyDiet)
        analytics.setUserProperty(concern, forName: userPropertyFocus)
    }

    /// Counts only, never which foods: the privacy policy promises no food names in analytics
    /// beyond search text.
    public func onboardingUsualDayBuilt(foodCount: Int, gapCount: Int) {
        analytics.log(event: eventOnboardingUsualDayBuilt, parameters: [
            parameterFoodCount: foodCount,
            parameterGapCount: gapCount,
        ])
    }

    public func onboardingPersonalResultShown(gapCount: Int) {
        analytics.log(event: eventOnboardingPersonalResultShown, parameters: [
            parameterGapCount: gapCount,
        ])
    }

    /// A meal logged from its usuals checklist. `editedCount` is how many foods were logged at a
    /// different amount than usual. Each food also logs `food_logged`.
    public func usualsLogged(foodCount: Int, editedCount: Int) {
        analytics.log(event: eventUsualsLogged, parameters: [
            parameterFoodCount: foodCount,
            parameterEditedCount: editedCount,
        ])
    }

    /// Nutrition Settings → Your Usual Day was changed. `food_count` is the new total.
    public func usualDayEdited(foodCount: Int) {
        analytics.log(event: eventUsualDayEdited, parameters: [
            parameterFoodCount: foodCount,
        ])
    }

    /// The daily stack was logged from the Supplements card. Each supplement also logs
    /// `food_logged`.
    public func supplementsLogged(count: Int) {
        analytics.log(event: eventSupplementsLogged, parameters: [
            parameterSupplementCount: count,
        ])
    }

    /// A custom food was saved with "This is a supplement" on. Logged instead of
    /// `custom_food_created`.
    public func supplementCreated() {
        analytics.log(event: eventSupplementCreated)
    }

    /// Something logged from the Apple Watch: `kind` is "water" or "usual_meal", and `food_count`
    /// how many foods a usual meal logged (0 for water). No food names. Each food also logs
    /// `food_logged`.
    public func watchLogged(kind: String, foodCount: Int) {
        analytics.log(event: eventWatchLogged, parameters: [
            parameterKind: kind,
            parameterFoodCount: foodCount,
        ])
    }

    /// Whether the watch app is on the user's paired Apple Watch, as a user property, so logging
    /// can be compared between people with and without it.
    public func watchAppInstalled(_ isInstalled: Bool) {
        analytics.setUserProperty(isInstalled ? "true" : "false", forName: userPropertyWatchAppInstalled)
    }

    public func settingsPersonalizationUpdated(diet: String, concern: String) {
        analytics.log(event: eventSettingsPersonalizationUpdated, parameters: [
            parameterDiet: diet,
            parameterConcern: concern,
        ])
        setPersonalizationUserProperties(diet: diet, concern: concern)
    }

    /// How many meals make a full day for this user, answered in onboarding or changed in Nutrition
    /// Settings (`source`). Also a user property, so `first_full_day_logged` can be split by it.
    public func mealsPerDaySelected(_ mealsPerDay: Int, source: String) {
        analytics.log(event: eventMealsPerDaySelected, parameters: [
            parameterMealsPerDay: mealsPerDay,
            parameterSource: source,
        ])
        analytics.setUserProperty(String(mealsPerDay), forName: userPropertyMealsPerDay)
    }

    public func onboardingCompleted(totalSeconds: Int, diet: String, concern: String, subscribed: Bool) {
        analytics.log(event: eventOnboardingCompleted, parameters: [
            parameterTotalSeconds: totalSeconds,
            parameterDiet: diet,
            parameterConcern: concern,
            // GA4 parameters have no boolean type.
            parameterSubscribed: subscribed ? 1 : 0,
        ])
    }

    public func customFoodCreated() {
        analytics.log(event: eventCustomFoodCreated)
    }

    public func customFoodEdited() {
        analytics.log(event: eventCustomFoodEdited)
    }

    public func customFoodDeleted() {
        analytics.log(event: eventCustomFoodDeleted)
    }

    public func goalSet(goalName: String) {
        analytics.log(event: eventGoalSet, parameters: [parameterGoalName: goalName])
    }

    public func streakMilestoneReached(days: Int) {
        analytics.log(event: eventStreakMilestoneReached, parameters: [parameterStreakDays: days])
    }

    /// Apple's rating prompt was requested. Apple decides whether it actually appears.
    /// `loggedDays` is how many days have food logged, which is what the request waits on.
    public func reviewRequested(streakDays: Int, loggedDays: Int) {
        analytics.log(event: eventReviewRequested, parameters: [
            parameterStreakDays: streakDays,
            parameterLoggedDays: loggedDays,
        ])
    }

    public func notificationPermissionResult(_ result: NotificationPermissionResult) {
        analytics.log(event: eventNotificationPermissionResult, parameters: [parameterResult: result.rawValue])
    }

    public func searchReturnedNoResults(query: String) {
        analytics.log(event: eventSearchNoResults, parameters: [analytics.parameterSearchTerm: query])
    }

    public func searchCorrected(query: String, correctedQuery: String) {
        analytics.log(event: eventSearchCorrected, parameters: [
            analytics.parameterSearchTerm: query,
            parameterCorrectedQuery: correctedQuery,
        ])
    }

    /// The user's first full day: every meal they normally eat, logged (see `FullLoggingDay`), or
    /// the day they tapped "Done for today". `completedBy` says which: `meals` or `done_button`
    /// (`FirstFullDayCompletion`, passed as text because the widget target builds this file too).
    /// `minutesSinceOnboarding` and `dayNumber` (1 = the day onboarding started) are -1 when
    /// onboarding's start wasn't recorded.
    public func firstFullDayLogged(minutesSinceOnboarding: Int?, dayNumber: Int?, foodCount: Int, completedBy: String) {
        analytics.log(event: eventFirstFullDayLogged, parameters: [
            "minutes_since_onboarding": minutesSinceOnboarding ?? -1,
            "day_number": dayNumber ?? -1,
            "food_count": foodCount,
            "completed_by": completedBy,
        ])
    }

    /// An empty meal was filled in one tap from the same meal on an earlier day.
    public func mealRepeated(foodCount: Int, daysBack: Int) {
        analytics.log(event: eventMealRepeated, parameters: [
            "food_count": foodCount,
            "days_back": daysBack,
        ])
    }

    /// No food matched the whole search, so it was shown as one section per food it names
    /// ("bagel with cream cheese" -> "Bagel | Cream cheese").
    public func searchSplit(query: String, parts: [String]) {
        analytics.log(event: eventSearchSplit, parameters: [
            analytics.parameterSearchTerm: query,
            parameterSearchParts: parts.joined(separator: " | "),
        ])
    }

    /// A USDA food from search results was logged. `position` is 1-based within the Foods list, so
    /// searches where people keep logging something far down show where ranking needs work.
    public func searchResultPicked(query: String, position: Int, resultCount: Int) {
        analytics.log(event: eventSearchResultPicked, parameters: [
            analytics.parameterSearchTerm: query,
            parameterPosition: position,
            parameterResultCount: resultCount,
        ])
    }

    public func customFoodEntryOpened(source: String) {
        analytics.log(event: eventCustomFoodEntryOpened, parameters: [parameterSource: source])
    }

    private let eventFirstDayRecapShown = "first_day_recap_shown"
    private let eventFirstDayRecapAction = "first_day_recap_action"
    private let parameterLowCount = "low_count"
    private let parameterUnnamedCount = "unnamed_count"
    private let parameterIsSubscribed = "is_subscribed"
    private let parameterUsedReferenceAge = "used_reference_age"
    private let parameterAction = "action"

    public func firstDayRecapShown(lowCount: Int, unnamedCount: Int, isSubscribed: Bool, usedReferenceAge: Bool) {
        analytics.log(event: eventFirstDayRecapShown, parameters: [
            parameterLowCount: lowCount,
            parameterUnnamedCount: unnamedCount,
            parameterIsSubscribed: isSubscribed,
            parameterUsedReferenceAge: usedReferenceAge,
        ])
    }

    /// The first thing the user did on the recap: "trial_started", "purchased", "all_plans",
    /// "purchased_all_plans", "not_now" or "done" (subscribers).
    public func firstDayRecapAction(action: String) {
        analytics.log(event: eventFirstDayRecapAction, parameters: [parameterAction: action])
    }

    private let eventJanuaryChallengeDay = "january_challenge_day"
    private let eventJanuaryChallengeLookOpened = "january_challenge_look_opened"
    private let parameterDay = "day"

    /// A full day counted toward the January challenge (see `JanuaryChallenge`). `day` runs from
    /// 1 to 7 and each is sent once, so the events add up to a funnel.
    public func januaryChallengeDayCompleted(day: Int) {
        analytics.log(event: eventJanuaryChallengeDay, parameters: [parameterDay: day])
    }

    /// The look the challenge ends in was opened for the first time.
    public func januaryChallengeLookOpened(isSubscribed: Bool) {
        analytics.log(event: eventJanuaryChallengeLookOpened, parameters: [parameterIsSubscribed: isSubscribed])
    }

    private let eventSearchLogOpened = "search_log_opened"
    private let eventSearchLogFoodChanged = "search_log_food_changed"

    /// The user opened the list of foods logged during this search.
    public func searchLogOpened(foodCount: Int) {
        analytics.log(event: eventSearchLogOpened, parameters: [parameterFoodCount: foodCount])
    }

    /// A food was fixed from that list: "edited" or "deleted".
    public func searchLogFoodChanged(action: String) {
        analytics.log(event: eventSearchLogFoodChanged, parameters: [parameterAction: action])
    }

    private let eventBarcodeScanInitiated = "barcode_scan_initiated"
    private let eventBarcodeScanCompleted = "barcode_scan_completed"
    private let eventBarcodeFallbackTaken = "barcode_fallback_taken"
    private let parameterFound = "found"
    private let parameterPath = "path"

    public func barcodeScanInitiated() {
        analytics.log(event: eventBarcodeScanInitiated)
    }

    public func barcodeScanCompleted(found: Bool) {
        analytics.log(event: eventBarcodeScanCompleted, parameters: [parameterFound: found])
    }

    public func barcodeFallbackTaken(path: String) {
        analytics.log(event: eventBarcodeFallbackTaken, parameters: [parameterPath: path])
    }

    private let eventHealthSyncEnabled = "health_sync_enabled"
    private let eventHealthSyncDisabled = "health_sync_disabled"

    public func healthSyncEnabled() {
        analytics.log(event: eventHealthSyncEnabled)
    }

    public func healthSyncDisabled() {
        analytics.log(event: eventHealthSyncDisabled)
    }

    private let eventWeightLogged = "weight_logged"
    private let eventWeightDeleted = "weight_deleted"

    public func weightLogged() {
        analytics.log(event: eventWeightLogged)
    }

    public func weightDeleted() {
        analytics.log(event: eventWeightDeleted)
    }

    private let eventTrendNutrientViewed = "trend_nutrient_viewed"
    private let parameterNutrient = "nutrient"

    public func trendNutrientViewed(nutrientName: String) {
        analytics.log(event: eventTrendNutrientViewed, parameters: [parameterNutrient: nutrientName])
    }

    private let eventDataExported = "data_exported"
    private let parameterFoodCount = "food_count"

    public func dataExported(foodCount: Int) {
        analytics.log(event: eventDataExported, parameters: [parameterFoodCount: foodCount])
    }

    // MARK: - Premium Feature Engagement

    private let eventPremiumFeatureTapped = "premium_feature_tapped"
    private let parameterFeature = "feature"

    public func premiumFeatureTapped(feature: String) {
        analytics.log(event: eventPremiumFeatureTapped, parameters: [parameterFeature: feature])
    }
}
