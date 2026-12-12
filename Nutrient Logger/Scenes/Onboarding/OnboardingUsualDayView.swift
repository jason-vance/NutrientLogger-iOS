//
//  OnboardingUsualDayView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI
import SwinjectAutoregistration

/// Onboarding step where the user taps in a normal day (see `UsualDayPicker`). The picks are saved
/// as the user's usuals and drive the next step's "A day like this runs short on…" result.
struct OnboardingUsualDayView: View {

    let diet: NutritionDietPreset
    // Owned by OnboardingView so the picks survive going back and forth between steps.
    @Binding var picks: [UsualFood]
    let onContinue: (UsualDayLoader.Day) -> Void

    @Inject private var engagementAnalytics: EngagementAnalytics
    @Inject private var userService: UserService
    @Inject private var remoteDatabase: RemoteDatabase
    @Inject private var rdiLibrary: NutrientRdiLibrary

    @State private var meal: MealTime
    @State private var isBuilding = false

    init(
        diet: NutritionDietPreset,
        mealsPerDay: MealsPerDay,
        picks: Binding<[UsualFood]>,
        onContinue: @escaping (UsualDayLoader.Day) -> Void
    ) {
        self.diet = diet
        _picks = picks
        self.onContinue = onContinue
        _meal = State(initialValue: UsualDayFoods.startingMeal(for: mealsPerDay))
    }

    private func continueAction() {
        guard !isBuilding else { return }
        isBuilding = true

        let picks = self.picks
        Task { await userService.saveUsuals(picks) }

        Task {
            let day = await UsualDayLoader.load(
                picks,
                diet: diet,
                rdiLibrary: rdiLibrary,
                remoteDatabase: remoteDatabase
            )
            engagementAnalytics.onboardingUsualDayBuilt(foodCount: picks.count, gapCount: day.report.gaps.count)
            isBuilding = false
            onContinue(day)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tap what you eat on a normal day")
                        .font(.title.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Rough is fine. We'll use typical portions.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                UsualDayPicker(diet: diet, picks: $picks, meal: $meal)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .readableContentWidth()
        .onboardingActionBar {
            LogActionButton(
                title: isBuilding ? "Checking your day…" : "See what you're missing",
                detail: UsualDayFoods.pickCountText(picks.count),
                isEnabled: picks.count >= UsualDayFoods.minimumPicks && !isBuilding,
                action: continueAction
            )
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }
    let _ = swinjectContainer.autoregister(UserService.self) { MockUserService(currentUser: .sample) }
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }

    ZStack {
        Color(.systemBackground).ignoresSafeArea()
        OnboardingUsualDayView(diet: .balanced, mealsPerDay: .threeOrMore, picks: .constant([]), onContinue: { _ in })
    }
}
