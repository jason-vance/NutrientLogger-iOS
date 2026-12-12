//
//  OnboardingView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 7/6/26.
//

import SwiftUI
import SwinjectAutoregistration

struct OnboardingView: View {

    let onComplete: () -> Void

    @Inject private var engagementAnalytics: EngagementAnalytics
    @Inject private var remoteDatabase: RemoteDatabase
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @AppStorage("hasStartedOnboarding") private var hasStartedOnboarding: Bool = false
    @AppStorage("onboardingStartedAt") private var onboardingStartedAt: Double = 0
    @AppStorage("onboardingCompletedAt") private var onboardingCompletedAt: Double = 0
    @AppStorage("hasPromptedForNotifications") private var hasPromptedForNotifications: Bool = false

    @State private var step: Int = 0
    @State private var navigatingBackward = false
    @State private var selectedDiet: NutritionDietPreset = .default
    @State private var selectedConcern: NutritionConcern = .default
    @State private var selectedMealsPerDay: MealsPerDay = .default
    /// The foods tapped in on the usual-day step, and what they ran short on. The steps after it
    /// all speak to those gaps.
    @State private var usualPicks: [UsualFood] = []
    @State private var usualDay: UsualDayLoader.Day?
    private var usualDayReport: UsualDayReport { usualDay?.report ?? UsualDayReport(gaps: []) }
    /// When the current step came on screen, for time-per-step.
    @State private var stepStartedAt: Date = .now

    private static let totalSteps = 6
    private static let stepNames = ["personalization", "usual_day", "personal_result", "premium_preview", "paywall", "notification"]

    private func trackStepViewed(_ step: Int) {
        guard Self.stepNames.indices.contains(step) else { return }
        engagementAnalytics.onboardingStepViewed(stepName: Self.stepNames[step], stepIndex: step)
    }

    private func trackStepCompleted() {
        guard Self.stepNames.indices.contains(step) else { return }
        engagementAnalytics.onboardingStepCompleted(
            stepName: Self.stepNames[step],
            stepIndex: step,
            secondsOnStep: Int(Date.now.timeIntervalSince(stepStartedAt))
        )
    }

    private func advance() {
        trackStepCompleted()
        navigatingBackward = false
        withAnimation(.easeInOut(duration: 0.3)) {
            step += 1
        }
    }

    private func goBack() {
        if Self.stepNames.indices.contains(step) {
            engagementAnalytics.onboardingStepBack(stepName: Self.stepNames[step], stepIndex: step)
        }
        navigatingBackward = true
        withAnimation(.easeInOut(duration: 0.3)) {
            step -= 1
        }
    }

    private var stepTransition: AnyTransition {
        navigatingBackward
            ? .asymmetric(insertion: .move(edge: .leading), removal: .move(edge: .trailing))
            : .asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading))
    }

    private func finishOnboarding() {
        hasPromptedForNotifications = true
        onboardingCompletedAt = Date.now.timeIntervalSince1970
        trackStepCompleted()
        engagementAnalytics.onboardingCompleted(
            totalSeconds: onboardingStartedAt > 0 ? Int(Date.now.timeIntervalSince1970 - onboardingStartedAt) : 0,
            diet: selectedDiet.rawValue,
            concern: selectedConcern.rawValue,
            subscribed: subscriptionManager.isSubscribed
        )
        onComplete()
    }

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                ZStack {
                    ProgressDots(step: step)

                    HStack {
                        if step > 0 {
                            Button(action: goBack) {
                                Image(systemName: "chevron.left")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .padding(8)
                            }
                            .transition(.opacity)
                        }
                        Spacer()
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 8)
                .padding(.horizontal, 8)

                stepContent
                    // Each step lays out as one unit, so nothing inside it can skip the slide.
                    .geometryGroup()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            // So the usual-day check isn't kept waiting on a cold food database.
            UsualDayLoader.warmUp(remoteDatabase: remoteDatabase)
            hasStartedOnboarding = true
            if onboardingStartedAt == 0 {
                onboardingStartedAt = Date.now.timeIntervalSince1970
            }
            trackStepViewed(step)
        }
        .onChange(of: step) { _, newStep in
            stepStartedAt = .now
            trackStepViewed(newStep)
        }
    }

    @ViewBuilder private var stepContent: some View {
        switch step {
        case 0:
            OnboardingPersonalizationView(
                diet: $selectedDiet,
                concern: $selectedConcern,
                mealsPerDay: $selectedMealsPerDay,
                onContinue: advance
            )
            .transition(stepTransition)
        case 1:
            OnboardingUsualDayView(
                diet: selectedDiet,
                mealsPerDay: selectedMealsPerDay,
                picks: $usualPicks,
                onContinue: { day in
                    usualDay = day
                    advance()
                }
            )
            .transition(stepTransition)
        case 2:
            OnboardingPersonalResultView(day: usualDay ?? .empty, onContinue: advance)
            .transition(stepTransition)
        case 3:
            OnboardingPremiumPreviewView(report: usualDayReport, onContinue: advance)
                .transition(stepTransition)
        case 4:
            // Buying, restoring or skipping moves on to the reminder question.
            OnboardingPaywallView(headline: usualDayReport.paywallHeadline, onComplete: advance)
                .transition(stepTransition)
        default:
            OnboardingNotificationView(
                text: usualDayReport.reminderText,
                onContinue: finishOnboarding
            )
            .transition(stepTransition)
        }
    }

    @ViewBuilder private func ProgressDots(step: Int) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<Self.totalSteps, id: \.self) { i in
                Capsule()
                    .fill(i == step ? Color.primary : Color.primary.opacity(0.3))
                    .frame(width: i == step ? 24 : 8, height: 8)
                    .animation(.spring(duration: 0.3), value: step)
            }
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }
    let _ = swinjectContainer.autoregister(SubscriptionAnalytics.self) { MockSubscriptionAnalytics() }
    let _ = swinjectContainer.autoregister(UserService.self) { MockUserService(currentUser: .sample) }
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }

    OnboardingView(onComplete: {})
        .environmentObject(SubscriptionManager(isForScreenshots: true))
}
