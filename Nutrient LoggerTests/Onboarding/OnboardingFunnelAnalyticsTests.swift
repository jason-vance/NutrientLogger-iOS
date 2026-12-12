//
//  OnboardingFunnelAnalyticsTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 11/7/26.
//

import Testing

struct OnboardingFunnelAnalyticsTests {

    private let engine = MockAnalyticsEngine()
    private var analytics: DefaultAnalytics { DefaultAnalytics(analyticsEngine: engine) }

    private func lastEvent() -> (name: String, parameters: [String: Any])? {
        engine.loggedEvents.last.map { ($0.0, $0.1) }
    }

    @Test func logsTimeSpentOnAStep() {
        analytics.onboardingStepCompleted(stepName: "usual_day", stepIndex: 1, secondsOnStep: 14)
        let event = lastEvent()
        #expect(event?.name == "onboarding_step_completed")
        #expect(event?.parameters["step_name"] as? String == "usual_day")
        #expect(event?.parameters["step_index"] as? Int == 1)
        #expect(event?.parameters["seconds_on_step"] as? Int == 14)
    }

    @Test func logsGoingBack() {
        analytics.onboardingStepBack(stepName: "personal_result", stepIndex: 2)
        #expect(lastEvent()?.name == "onboarding_step_back")
        #expect(lastEvent()?.parameters["step_name"] as? String == "personal_result")
    }

    @Test func theUsualDayLogsCountsAndNoFoodNames() {
        analytics.onboardingUsualDayBuilt(foodCount: 7, gapCount: 4)
        let event = lastEvent()
        #expect(event?.name == "onboarding_usual_day_built")
        #expect(event?.parameters["food_count"] as? Int == 7)
        #expect(event?.parameters["gap_count"] as? Int == 4)
        #expect(event?.parameters.count == 2)
    }

    @Test func loggingAUsualMealSaysHowManyAmountsChanged() {
        analytics.usualsLogged(foodCount: 3, editedCount: 1)
        #expect(lastEvent()?.name == "usuals_logged")
        #expect(lastEvent()?.parameters["food_count"] as? Int == 3)
        #expect(lastEvent()?.parameters["edited_count"] as? Int == 1)
    }

    @Test func editingTheUsualDayLogsTheNewCount() {
        analytics.usualDayEdited(foodCount: 9)
        #expect(lastEvent()?.name == "usual_day_edited")
        #expect(lastEvent()?.parameters["food_count"] as? Int == 9)
        #expect(lastEvent()?.parameters.count == 1)
    }

    @Test func loggingTheSupplementStackCountsSupplements() {
        analytics.supplementsLogged(count: 4)
        #expect(lastEvent()?.name == "supplements_logged")
        #expect(lastEvent()?.parameters["supplement_count"] as? Int == 4)
        #expect(lastEvent()?.parameters.count == 1)
    }

    @Test func makingASupplementLogsItsOwnEvent() {
        analytics.supplementCreated()
        #expect(lastEvent()?.name == "supplement_created")
    }

    @Test func thePersonalResultLogsItsGapCount() {
        analytics.onboardingPersonalResultShown(gapCount: 3)
        #expect(lastEvent()?.name == "onboarding_personal_result_shown")
        #expect(lastEvent()?.parameters["gap_count"] as? Int == 3)
    }

    @Test func completionCarriesTheAnswersAndOutcome() {
        analytics.onboardingCompleted(totalSeconds: 95, diet: "carnivore", concern: "energy", subscribed: true)
        let event = lastEvent()
        #expect(event?.name == "onboarding_completed")
        #expect(event?.parameters["total_seconds"] as? Int == 95)
        #expect(event?.parameters["diet"] as? String == "carnivore")
        #expect(event?.parameters["concern"] as? String == "energy")
        #expect(event?.parameters["subscribed"] as? Int == 1)
    }

    @Test func personalizationSetsUserProperties() {
        analytics.onboardingPersonalizationSelected(diet: "ketoLowCarb", concern: "weightLoss")
        #expect(engine.userProperties["diet"] == "ketoLowCarb")
        #expect(engine.userProperties["nutrition_focus"] == "weightLoss")

        analytics.settingsPersonalizationUpdated(diet: "paleo", concern: "generalHealth")
        #expect(engine.userProperties["diet"] == "paleo")
        #expect(engine.userProperties["nutrition_focus"] == "generalHealth")
    }

    @Test func mealsPerDayIsAnEventAndAUserProperty() {
        analytics.mealsPerDaySelected(2, source: "onboarding")
        #expect(lastEvent()?.name == "meals_per_day_selected")
        #expect(lastEvent()?.parameters["meals_per_day"] as? Int == 2)
        #expect(lastEvent()?.parameters["source"] as? String == "onboarding")
        #expect(engine.userProperties["meals_per_day"] == "2")

        analytics.mealsPerDaySelected(1, source: "settings")
        #expect(lastEvent()?.parameters["source"] as? String == "settings")
        #expect(engine.userProperties["meals_per_day"] == "1")
    }

    @Test func firstFullDaySaysHowTheDayWasCompleted() {
        analytics.firstFullDayLogged(minutesSinceOnboarding: 42, dayNumber: 1, foodCount: 3, completedBy: "done_button")
        let event = lastEvent()
        #expect(event?.name == "first_full_day_logged")
        #expect(event?.parameters["minutes_since_onboarding"] as? Int == 42)
        #expect(event?.parameters["day_number"] as? Int == 1)
        #expect(event?.parameters["food_count"] as? Int == 3)
        #expect(event?.parameters["completed_by"] as? String == "done_button")
    }

    @Test func firstFullDayWithoutAnOnboardingStartLogsMinusOne() {
        analytics.firstFullDayLogged(minutesSinceOnboarding: nil, dayNumber: nil, foodCount: 5, completedBy: "meals")
        #expect(lastEvent()?.parameters["minutes_since_onboarding"] as? Int == -1)
        #expect(lastEvent()?.parameters["day_number"] as? Int == -1)
        #expect(lastEvent()?.parameters["completed_by"] as? String == "meals")
    }

    @Test func reviewRequestCarriesTheDaysLogged() {
        analytics.reviewRequested(streakDays: 1, loggedDays: 3)
        #expect(lastEvent()?.name == "review_requested")
        #expect(lastEvent()?.parameters["streak_days"] as? Int == 1)
        #expect(lastEvent()?.parameters["logged_days"] as? Int == 3)
    }

    @Test func onboardingPaywallHasItsOwnTrigger() {
        analytics.paywallShown(trigger: .onboarding)
        #expect(lastEvent()?.parameters["trigger"] as? String == "onboarding")
    }
}
