//
//  UserMealsView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/13/25.
//

import SwiftUI
import SwinjectAutoregistration
import SwiftData

struct UserMealsView: View {
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.presentationMode) private var presentationMode
    
    @Inject private var analytics: UserMealsAnalytics

    @State private var isLoading: Bool = true
    @Query private var meals: [Meal]
    
    private var displayMeals: [Meal] {
        meals.sorted { $0.name < $1.name }
    }
    
    /// The copy being made of a meal, open in the editor.
    @State private var duplicateBeingMade: Meal.Duplicate?

    private func delete(_ meal: Meal) {
        modelContext.delete(meal)
    }

    /// Opens a copy of `meal` in the editor as "<name> copy". It's saved only if the user saves it.
    private func duplicate(_ meal: Meal) {
        duplicateBeingMade = Meal.Duplicate(
            name: meal.name,
            servings: meal.servings,
            foods: meal.foodsWithPortions,
            existingNames: meals.map(\.name)
        )
    }
    
    var body: some View {
        List {
            PremiumCTARow(trigger: .smartPaywall, size: .medium)
            if meals.isEmpty {
                ContentUnavailableView(
                    "No Meals... Yet!",
                    systemImage: "frying.pan",
                    description: Text("You haven't created any meals yet. Tap the plus (+) button in the bottom right corner to get started!")
                )
                .listRowDefaultModifiers()
            } else {
                Section {
                    ForEach(displayMeals) { meal in
                        MealRow(meal)
                            // Both edges are spelled out: adding swipe actions of our own stops
                            // SwiftUI from supplying Delete.
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    delete(meal)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                DuplicateButton(meal)
                                    .tint(.accentColor)
                            }
                            .contextMenu {
                                DuplicateButton(meal)
                                Button(role: .destructive) {
                                    delete(meal)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    HStack {
                        Image(systemName: "frying.pan")
                        Text("My Meals")
                        Spacer()
                    }
                }
            }
            SpaceForFab()
        }
        .listDefaultModifiers()
        .animation(.snappy, value: meals)
        .navigationBarBackButtonHidden()
        .toolbar { Toolbar() }
        .overlay(alignment: .bottomTrailing) {
            AddMealButton()
        }
        .navigationDestination(item: $duplicateBeingMade) { duplicate in
            EditMealView(duplicating: duplicate)
        }
    }

    @ViewBuilder private func DuplicateButton(_ meal: Meal) -> some View {
        Button {
            duplicate(meal)
        } label: {
            Label("Duplicate", systemImage: "plus.square.on.square")
        }
    }
    
    @ToolbarContentBuilder private func Toolbar() -> some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text("My Meals")
                .bold()
        }
        ToolbarItem(placement: .topBarLeading) {
            BackButton()
        }
    }
    
    @ViewBuilder private func BackButton() -> some View {
        Button(action: {
            presentationMode.wrappedValue.dismiss()
        }) {
            Image(systemName: "arrow.backward")
        }
    }
    
    @ViewBuilder private func MealRow(_ meal: Meal) -> some View {
        NavigationLink {
            EditMealView(mealToEdit: meal)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(meal.name)
                if let makes = Meal.makesText(servings: meal.servings) {
                    Text(makes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listRowDefaultModifiers()
    }
    
    @ViewBuilder private func SpaceForFab() -> some View {
        Spacer(minLength: 100)
            .listRowDefaultModifiers()
    }
    
    @ViewBuilder private func AddMealButton() -> some View {
        NavigationFab(systemName: "plus") {
            EditMealView()
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(UserMealsAnalytics.self) {MockUserMealsAnalytics()}

    NavigationStack {
        UserMealsView()
    }
}
