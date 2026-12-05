//
//  JanuaryChallengeCard.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/5/26.
//

import SwiftUI

/// The January challenge on the Nutrition tab: the days counted so far, and once all seven are
/// in, the way into the look at them. See `JanuaryChallenge`.
struct JanuaryChallengeCard: View {

    let status: JanuaryChallenge.Status
    let diet: NutritionDietPreset?
    let mealsPerDay: MealsPerDay
    /// Opens the look. Only used once all seven days are in.
    let openLook: () -> Void

    private static let color = Color.indigo

    var body: some View {
        switch status {
        case .hidden:
            EmptyView()
        case .counting(let fullDays, let isTodayFull):
            CountingCard(fullDays: fullDays, isTodayFull: isTodayFull)
        case .lookReady:
            LookReadyCard()
        }
    }

    @ViewBuilder private func CountingCard(fullDays: Int, isTodayFull: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "flag.checkered")
                    .foregroundStyle(Self.color)
                Text(JanuaryChallenge.title(diet: diet))
                    .font(.subheadline.bold())
                Spacer()
                Text(JanuaryChallenge.dayLabel(fullDays: fullDays, isTodayFull: isTodayFull))
                    .font(.caption.bold())
                    .foregroundStyle(Self.color)
                    .contentTransition(.numericText())
            }
            ProgressView(value: Double(fullDays), total: Double(JanuaryChallenge.goal))
                .tint(Self.color)
            Text(JanuaryChallenge.caption(fullDays: fullDays, isTodayFull: isTodayFull, mealsPerDay: mealsPerDay))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .inCard(backgroundColor: Self.color)
        .animation(.snappy, value: fullDays)
        .animation(.snappy, value: isTodayFull)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func LookReadyCard() -> some View {
        Button(action: openLook) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title3)
                    .foregroundStyle(Self.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(JanuaryChallenge.lookReadyTitle(diet: diet))
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text(JanuaryChallenge.lookReadyCaption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding()
            .inCard(backgroundColor: Self.color)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The look the challenge ends in: the Weekly Nutrient Watch for its seven days, open to everyone
/// this once.
struct JanuaryChallengeLookView: View {

    /// The food logged on the challenge's seven days.
    let foods: [ConsumedFood]
    let diet: NutritionDietPreset?

    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    @State private var showMarketingView = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 2 * .spacingDefault) {
                    Text("Your seven full days, averaged: what ran low, what ran high and what's out of balance.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    DashboardWeeklyNutrientWatchSection(
                        allConsumedFoods: foods,
                        date: .today,
                        forceUnlocked: true,
                        fixedPeriodTitle: "Your 7 Days"
                    )
                    if !subscriptionManager.isSubscribed {
                        Text("This is the Weekly Nutrient Watch from Premium, free this once for finishing the week. Premium keeps it going on everything you log.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .readableContentWidth()
            .navigationTitle(JanuaryChallenge.title(diet: diet))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .bold()
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !subscriptionManager.isSubscribed {
                    LogActionButton(title: "See Premium", detail: "Get this every week", isEnabled: true) {
                        showMarketingView = true
                    }
                }
            }
            .sheet(isPresented: $showMarketingView) {
                MarketingView(trigger: .januaryChallenge)
            }
        }
    }
}

#Preview("Card") {
    VStack(spacing: 12) {
        JanuaryChallengeCard(
            status: .counting(fullDays: 0, isTodayFull: false),
            diet: .carnivore,
            mealsPerDay: .one,
            openLook: {}
        )
        JanuaryChallengeCard(
            status: .counting(fullDays: 3, isTodayFull: true),
            diet: nil,
            mealsPerDay: .threeOrMore,
            openLook: {}
        )
        JanuaryChallengeCard(status: .lookReady, diet: .ketoLowCarb, mealsPerDay: .two, openLook: {})
    }
    .padding()
}
