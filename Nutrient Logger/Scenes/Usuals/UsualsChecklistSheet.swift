//
//  UsualsChecklistSheet.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI
import SwiftData
import SwinjectAutoregistration

/// "Log your usual breakfast": every usual for the meal, ticked, at its usual amount. Untick what
/// you skipped, change an amount, and log the rest in one tap. Amounts changed here are for this
/// log only; the usuals themselves are changed in Nutrition Settings → Your Usual Day.
struct UsualsChecklistSheet: View {

    let mealTime: MealTime
    let date: SimpleDate
    /// After the foods are saved, so the day's summary can be brought up to date.
    let onLogged: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Inject private var remoteDatabase: RemoteDatabase
    @Inject private var engagementAnalytics: EngagementAnalytics

    @State private var choices: [UsualChoice]
    @State private var calories: Double?

    init(mealTime: MealTime, date: SimpleDate, usuals: [UsualFood], onLogged: @escaping () -> Void) {
        self.mealTime = mealTime
        self.date = date
        self.onLogged = onLogged
        _choices = State(initialValue: UsualChoice.all(for: mealTime, in: usuals))
    }

    private var includedCount: Int { choices.filter(\.isIncluded).count }

    /// "Breakfast · 540 kcal · Today"
    private var logButtonDetail: String {
        var parts = [mealTime.rawValue]
        if let calories, includedCount > 0 {
            parts.append("\(calories.formatted(maxDigits: 0)) kcal")
        }
        parts.append(date.formatted())
        return parts.joined(separator: " · ")
    }

    /// Calories for the ticked foods at their chosen amounts.
    private var caloriesKey: String {
        choices.map { "\($0.id):\($0.isIncluded):\($0.amount)" }.joined(separator: ",")
    }

    private func updateCalories() async {
        var total = 0.0
        for choice in choices where choice.isIncluded {
            guard let food = try? remoteDatabase.getFood(String(choice.usual.fdcId))?.applyingPortion(choice.portion) else { continue }
            total += food.nutrientGroups.flatMap(\.nutrients)
                .first { $0.fdcNumber == FdcNutrientGroupMapper.NutrientNumber_Energy_KCal }?.amount ?? 0
        }
        calories = total
    }

    private func log() {
        let foodSaver = FoodSaver.forConsumedFoods(modelContext: modelContext)
        var loggedCount = 0
        for choice in choices where choice.isIncluded {
            guard var food = try? remoteDatabase.getFood(String(choice.usual.fdcId)) else { continue }
            food.dateLogged = date
            food.mealTime = mealTime
            do {
                // Through the same saver as any other log, so each food logs `food_logged`.
                try foodSaver.saveFoodItem(food, choice.portion)
                loggedCount += 1
            } catch {
                print("Failed to log usual food \(choice.usual.fdcId): \(error.localizedDescription)")
            }
        }
        try? modelContext.save()
        engagementAnalytics.usualsLogged(foodCount: loggedCount, editedCount: UsualChoice.editedCount(choices))
        Haptics.success()
        onLogged()
        dismiss()
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach($choices) { $choice in
                        ChoiceRow($choice)
                    }
                } footer: {
                    Text("Untick anything you skipped. To change your usuals, go to Nutrition Settings → Your Usual Day.")
                }
            }
            .navigationTitle("Your usual \(mealTime.rawValue.lowercased())")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                LogActionButton(
                    title: Usuals.logButtonTitle(count: includedCount),
                    detail: logButtonDetail,
                    isEnabled: includedCount > 0,
                    action: log
                )
            }
            .task(id: caloriesKey) { await updateCalories() }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private func ChoiceRow(_ choice: Binding<UsualChoice>) -> some View {
        let value = choice.wrappedValue
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy) { choice.wrappedValue.isIncluded.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: value.isIncluded ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(value.isIncluded ? Color.accentColor : .secondary)
                        .contentTransition(.symbolEffect(.replace))
                    Text(value.usual.name)
                        .lineLimit(2)
                        .foregroundStyle(value.isIncluded ? Color.primary : .secondary)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(value.usual.name)
            .accessibilityAddTraits(value.isIncluded ? .isSelected : [])

            Menu {
                ForEach(Usuals.amountOptions(for: value.usual).union(value.amount), id: \.self) { amount in
                    let summary = LogPortionDefaults.summary(amount: amount, portionName: value.usual.portionName)
                    Button {
                        choice.wrappedValue.amount = amount
                        choice.wrappedValue.isIncluded = true
                    } label: {
                        if amount == value.amount {
                            Label(summary, systemImage: "checkmark")
                        } else {
                            Text(summary)
                        }
                    }
                }
            } label: {
                Text(LogPortionDefaults.summary(amount: value.amount, portionName: value.usual.portionName))
                    .font(.caption.bold())
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.accentColor.opacity(value.isEdited ? 0.3 : 0.15)))
            }
            .accessibilityLabel("Amount for \(value.usual.name)")
        }
    }
}

private extension Array where Element == Double {
    /// The amounts with `amount` among them, in order.
    func union(_ amount: Double) -> [Double] {
        Array(Set(self + [amount])).sorted()
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }

    Color.clear.sheet(isPresented: .constant(true)) {
        UsualsChecklistSheet(
            mealTime: .breakfast,
            date: .today,
            usuals: UsualDayFoods.all.prefix(3).map { UsualDayFoods.usualFood($0, at: .breakfast) },
            onLogged: {}
        )
    }
}
