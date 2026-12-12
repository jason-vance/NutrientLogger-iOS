//
//  OnboardingPersonalResultView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 7/23/26.
//

import SwiftUI
import SwinjectAutoregistration

/// Onboarding step that scores the usual day the user just tapped in: "A day like this runs short
/// on vitamin D, calcium and magnesium", one line per gap on what running low over time can lead
/// to, then the day itself in the same dashboard sections the Nutrition tab uses. Because the
/// personalization step already reordered the Nutrition tab, the diet's watch nutrients sit at the
/// top of each group. Read-only.
struct OnboardingPersonalResultView: View {

    let report: UsualDayReport
    let onContinue: () -> Void

    @Inject private var engagementAnalytics: EngagementAnalytics

    @State private var foods: [FoodItem]
    @State private var meals: [DashboardMealList.Meal]
    @State private var consumedFoods: [ConsumedFood]

    /// Loaded by the usual-day step before this one is shown, not on appear: content that pops in
    /// mid-transition doesn't slide with the step and lands on top of the outgoing one.
    init(day: UsualDayLoader.Day, onContinue: @escaping () -> Void) {
        self.report = day.report
        self.onContinue = onContinue
        _foods = State(initialValue: day.foods)
        _meals = State(initialValue: day.meals)
        _consumedFoods = State(initialValue: day.consumed)
    }

    private var notedGaps: [(gap: UsualDayReport.Gap, note: LowIntakeNotes.Note)] {
        report.namedGaps.compactMap { gap in
            LowIntakeNotes.note(for: gap.id).map { (gap, $0) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 2 * .spacingDefault) {
                Header()
                if !notedGaps.isEmpty {
                    LowIntakeCard()
                }
                if !foods.isEmpty {
                    DashboardContent()
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
        .readableContentWidth()
        .onboardingActionBar {
            LogActionButton(title: "Is this every day?", detail: nil, isEnabled: true, reservesDetailLine: true, action: onContinue)
        }
        .onAppear {
            engagementAnalytics.onboardingPersonalResultShown(gapCount: report.gaps.count)
        }
    }

    @ViewBuilder private func Header() -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("YOUR USUAL DAY")
                .font(.caption.bold())
                .foregroundStyle(Color.accentColor)
            Text(report.headline)
                .font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
            Text("An estimate from typical portions, compared with general adult targets. Log real meals for the full picture across 80+ nutrients.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }

    /// What running low on each named gap can lead to, from the NIH fact sheets.
    @ViewBuilder private func LowIntakeCard() -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("What running low can lead to", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.primary)
            ForEach(notedGaps, id: \.gap.id) { item in
                let gap = item.gap
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(gap.name)
                            .font(.body.bold())
                        Spacer()
                        Text("\(Int((gap.percentOfGoal * 100).rounded()))% of goal")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text(item.note.text)
                        .font(.subheadline)
                        .foregroundStyle(Color.primary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text(LowIntakeNotes.disclaimer)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .inCard(backgroundColor: .orange)
    }

    @ViewBuilder private func DashboardContent() -> some View {
        let aggregator = NutrientDataAggregator(foods)
        DashboardMacrosSection(date: .today, aggregator: aggregator)
        DashboardWeeklyNutrientWatchSection(
            allConsumedFoods: consumedFoods,
            date: .today,
            userOverride: UsualDayLoader.referenceUser,
            forceUnlocked: true
        )
        MealsSection()
        DashboardVitaminsSection(aggregator: aggregator, userOverride: UsualDayLoader.referenceUser)
        DashboardMineralsSection(aggregator: aggregator, userOverride: UsualDayLoader.referenceUser)
        DashboardLipidsSection(aggregator: aggregator, userOverride: UsualDayLoader.referenceUser)
        DashboardAminoAcidsSection(aggregator: aggregator, userOverride: UsualDayLoader.referenceUser)
    }

    // Mirrors the Meals section on the real dashboard so the day's foods are visible, grouped by
    // meal, using the same DashboardMealRow.
    @ViewBuilder private func MealsSection() -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("Meals")
                    .listSectionHeader()
                Spacer()
            }
            VStack(spacing: 0) {
                ForEach(Array(meals.enumerated()), id: \.element.id) { index, meal in
                    if index > 0 {
                        Divider()
                            .padding(.leading, 16)
                    }
                    DashboardMealRow(meal: meal, date: .today)
                }
            }
            .padding(.vertical, 4)
            .inCard(backgroundColor: .gray)
            .padding(.top, .spacingDefault)
        }
    }
}

#Preview {
    @Previewable @State var day: UsualDayLoader.Day?
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(UserService.self) { UserServiceForScreenshots() }
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }

    ZStack {
        Color(.systemBackground).ignoresSafeArea()
        if let day {
            OnboardingPersonalResultView(day: day, onContinue: {})
        }
    }
    .task {
        day = await UsualDayLoader.load(
            UsualDayFoods.all.prefix(5).map { UsualDayFoods.usualFood($0, at: .lunch) },
            diet: .balanced,
            rdiLibrary: swinjectContainer~>NutrientRdiLibrary.self,
            remoteDatabase: swinjectContainer~>RemoteDatabase.self
        )
    }
}
