//
//  UsualDaySettingsView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI
import SwinjectAutoregistration

/// Nutrition Settings → Your Usual Day: the same grid onboarding uses, with each meal's foods
/// listed to change an amount or take one out. People who installed before 4.8 never saw the
/// onboarding step, so this is where they build theirs. Saves as it goes.
struct UsualDaySettingsView: View {

    @Inject private var userService: UserService
    @Inject private var engagementAnalytics: EngagementAnalytics

    @State private var picks: [UsualFood] = []
    @State private var meal: MealTime = .breakfast
    @State private var diet: NutritionDietPreset?
    @State private var didLoad = false
    /// What was saved when the screen opened, to log only a real change.
    @State private var openedWith: [UsualFood] = []

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        let user = userService.currentUser
        picks = user.usuals
        openedWith = user.usuals
        diet = user.dietPreset
        meal = Usuals.mealTimes(in: user.usuals).first ?? UsualDayFoods.startingMeal(for: user.mealsPerDay)
    }

    private func save() async {
        await userService.saveUsuals(picks)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("The foods you eat on a normal day. When one of these meals is still empty, the Nutrition tab offers to log them in one tap.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                UsualDayPicker(diet: diet, picks: $picks, meal: $meal, editsAmounts: true)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .readableContentWidth()
        .navigationTitle("Your Usual Day")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: loadIfNeeded)
        // Saves a moment after the last tap, so a run of taps is one write.
        .task(id: picks) {
            guard didLoad else { return }
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await save()
        }
        .onDisappear {
            // Leaving cancels a save that hadn't started yet.
            let picks = self.picks
            Task { await userService.saveUsuals(picks) }
            if picks != openedWith {
                engagementAnalytics.usualDayEdited(foodCount: picks.count)
                openedWith = picks
            }
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(UserService.self) { MockUserService(currentUser: .sample) }
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }

    NavigationStack {
        UsualDaySettingsView()
    }
}
