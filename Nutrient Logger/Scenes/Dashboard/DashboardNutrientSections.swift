//
//  DashboardNutrientSections.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/8/25.
//

import SwiftUI

struct DashboardNutrientSections: View {

    private let date: SimpleDate
    private let foods: [FoodItem]
    private let consumedFoods: [ConsumedFood]
    private let allConsumedFoods: [ConsumedFood]
    private let aggregator: NutrientDataAggregator

    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dataController: DataController
    @Inject private var engagementAnalytics: EngagementAnalytics
    @Inject private var userService: UserService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Re-reads the usuals when they're saved; the user profile isn't observable.
    @AppStorage(Usuals.changedAtKey) private var usualsChangedAt: Double = 0
    /// The meal whose usuals checklist is open.
    @State private var usualMeal: UsualMeal?
    /// Re-reads the supplement stack when it's saved.
    @AppStorage(Supplements.changedAtKey) private var supplementsChangedAt: Double = 0
    @ObservedObject private var customFoodDatabase = CustomFoodDatabase.shared
    @State private var showSupplements = false

    private struct UsualMeal: Identifiable {
        let mealTime: MealTime
        var id: String { mealTime.rawValue }
    }

    init(date: SimpleDate, foods: [FoodItem], consumedFoods: [ConsumedFood], allConsumedFoods: [ConsumedFood]) {
        self.date = date
        self.foods = foods
        self.consumedFoods = consumedFoods
        self.allConsumedFoods = allConsumedFoods
        self.aggregator = NutrientDataAggregator(foods)
    }

    var nutrientGroups: [NutrientGroup] {
        aggregator.nutrientGroups
    }

    var body: some View {
        VStack(spacing: 2 * .spacingDefault) {
            DashboardMacrosSection(date: date, aggregator: aggregator)
            DashboardWeeklyNutrientWatchSection(allConsumedFoods: allConsumedFoods, date: date)
                .id(ScreenshotScene.weeklyWatchId)
            MealsSection()
            DashboardVitaminsSection(aggregator: aggregator)
                .id(ScreenshotScene.vitaminsId)
            DashboardMineralsSection(aggregator: aggregator)
            DashboardCarbsSection(aggregator: aggregator)
            DashboardLipidsSection(aggregator: aggregator)
            DashboardAminoAcidsSection(aggregator: aggregator)
        }
        .padding(.horizontal)
        .environment(\.goalPulseDay, foods.first?.dateLogged)
        .sheet(item: $usualMeal) { usualMeal in
            UsualsChecklistSheet(
                mealTime: usualMeal.mealTime,
                date: date,
                usuals: userService.currentUser.usuals,
                onLogged: { dataController.updateDailySummary() }
            )
        }
        .sheet(isPresented: $showSupplements) {
            SupplementStackSheet(logDate: date, onLogged: { dataController.updateDailySummary() })
                .environmentObject(customFoodDatabase)
        }
    }

    /// Whether the user takes supplements: a stack, or a supplement food made. Only then does an
    /// empty Supplements card show.
    private var takesSupplements: Bool {
        let _ = supplementsChangedAt
        return !userService.currentUser.supplementStack.isEmpty
            || customFoodDatabase.foods.contains(where: \.isSupplement)
    }

    /// Adds the foods one at a time, each with a light tap, so the meal visibly fills in rather
    /// than appearing all at once. With Reduce Motion on they're added together.
    private func repeatMeal(_ previous: MealRepeat.Previous) {
        let copies = MealRepeat.copies(of: previous.foods, to: date)
        engagementAnalytics.mealRepeated(foodCount: previous.foods.count, daysBack: previous.daysBack)
        Task {
            for (index, food) in copies.enumerated() {
                if index > 0 && !reduceMotion {
                    try? await Task.sleep(for: .milliseconds(140))
                }
                withAnimation(reduceMotion ? nil : .snappy) {
                    modelContext.insert(food)
                    try? modelContext.save()
                }
                Haptics.tap(.light)
            }
            dataController.updateDailySummary()
            Haptics.success()
        }
    }

    @ViewBuilder private func MealsSection() -> some View {
        // DashboardMealList.from always returns every valid meal time (empty ones included), so
        // this section stays visible as a logging entry point even on a day with nothing logged.
        let meals = DashboardMealList.from(consumedFoods, includesSupplements: takesSupplements)
        let _ = usualsChangedAt
        let usuals = userService.currentUser.usuals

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
                    let isOpenMeal = date <= .today && meal.foods.isEmpty
                    if meal.mealTime == .supplements {
                        DashboardMealRow(
                            meal: meal,
                            date: date,
                            usualLabel: isOpenMeal ? Supplements.offerLabel : nil,
                            usualSystemImage: "pills",
                            onLogUsual: isOpenMeal ? { showSupplements = true } : nil
                        )
                    } else {
                        let usualsAtMeal = isOpenMeal ? Usuals.foods(for: meal.mealTime, in: usuals) : []
                        let previous = isOpenMeal
                            ? MealRepeat.previous(meal.mealTime, before: date, in: allConsumedFoods)
                            : nil
                        // When the last time was the usual, one offer is enough.
                        let repeatOffer = previous.flatMap { Usuals.isSameAsUsual($0.foods, usualsAtMeal: usualsAtMeal) ? nil : $0 }
                        DashboardMealRow(
                            meal: meal,
                            date: date,
                            usualLabel: usualsAtMeal.isEmpty ? nil : Usuals.offerLabel(for: meal.mealTime),
                            onLogUsual: usualsAtMeal.isEmpty ? nil : { usualMeal = UsualMeal(mealTime: meal.mealTime) },
                            repeatLabel: repeatOffer.map { MealRepeat.label(for: $0, mealTime: meal.mealTime, selectedDate: date) },
                            onRepeat: repeatOffer.map { previous in { repeatMeal(previous) } }
                        )
                    }
                }
            }
            .padding(.vertical, 4)
            .inCard(backgroundColor: .gray)
            .padding(.top, .spacingDefault)
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(UserService.self) { UserServiceForScreenshots() }
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }

    let food = try! RemoteDatabaseForScreenshots().getFood("asdf")!

    ScrollView {
        DashboardNutrientSections(date: .today, foods: [food], consumedFoods: [.dashboardSample], allConsumedFoods: [.dashboardSample])
    }
}
