//
//  UsualMealsView.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WatchKit

/// The meals the user has usual foods for. A tap asks, then logs every usual food for that meal
/// at its usual amount, today. A meal with food already shows "Logged today" and can be logged
/// again.
struct UsualMealsView: View {

    @Environment(WatchSession.self) private var session
    let day: WatchAppDay

    @State private var mealToLog: WatchAppDay.UsualMeal?

    var body: some View {
        List {
            if day.usualMeals.isEmpty {
                Text("Pick the foods you usually eat in Nutrient Logger on your iPhone: Nutrition Settings → Your Usual Day.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
            ForEach(day.usualMeals) { meal in
                Button {
                    mealToLog = meal
                } label: {
                    UsualMealRow(meal: meal)
                }
            }
        }
        .navigationTitle("Usual Meals")
        .containerBackground(WatchStyle.protein.gradient.opacity(0.3), for: .tabView)
        .confirmationDialog(
            mealToLog.map { title(for: $0) } ?? "",
            isPresented: Binding(get: { mealToLog != nil }, set: { if !$0 { mealToLog = nil } }),
            titleVisibility: .visible,
            presenting: mealToLog
        ) { meal in
            Button("Log \(meal.mealTime)") {
                withAnimation {
                    session.log(.logUsualMeal(mealTime: meal.mealTime))
                }
                WKInterfaceDevice.current().play(.success)
                mealToLog = nil
            }
            Button("Cancel", role: .cancel) {
                mealToLog = nil
            }
        } message: { meal in
            Text("\(meal.foodNames.joined(separator: ", ")) · \(WatchStyle.whole(meal.calories)) kcal")
        }
    }

    private func title(for meal: WatchAppDay.UsualMeal) -> String {
        let name = meal.mealTime.lowercased()
        return meal.isLoggedToday ? "You've logged \(name) today. Log your usual \(name) again?" : "Log your usual \(name)?"
    }
}

private struct UsualMealRow: View {
    let meal: WatchAppDay.UsualMeal

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(meal.mealTime)
                    .font(.headline)
                Spacer(minLength: 4)
                if meal.isLoggedToday {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
            Text(meal.foodNames.joined(separator: ", "))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Text(detail)
                .font(.caption2)
                .foregroundStyle(meal.isLoggedToday ? .green : .secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var detail: String {
        let count = meal.foodNames.count == 1 ? "1 food" : "\(meal.foodNames.count) foods"
        let calories = "\(WatchStyle.whole(meal.calories)) kcal"
        return meal.isLoggedToday ? "\(count) · \(calories) · Logged today" : "\(count) · \(calories)"
    }
}

#Preview {
    NavigationStack {
        UsualMealsView(day: .demo())
            .environment(WatchSession.shared)
    }
}
