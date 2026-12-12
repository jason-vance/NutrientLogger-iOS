//
//  UsualDayPicker.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI
import SwinjectAutoregistration

/// Builds a usual day: pick a meal, tap the foods usually eaten at it on a grid of everyday foods
/// that fit the diet, and search for anything the grid doesn't show. Used by onboarding's
/// "Tap what you eat on a normal day" step and by Nutrition Settings → Your Usual Day.
struct UsualDayPicker: View {

    let diet: NutritionDietPreset?
    @Binding var picks: [UsualFood]
    @Binding var meal: MealTime
    /// Settings lists every food at the meal with its amount, to change or remove. Onboarding
    /// keeps it light: it lists only the foods added by search, so they can be taken out.
    var editsAmounts = false

    @Inject private var remoteDatabase: RemoteDatabase

    @State private var searchText = ""
    @State private var searchResults: [FdcSearchableFood] = []
    @FocusState private var isSearchFocused: Bool

    private var grid: [UsualDayFoods.Food] { UsualDayFoods.grid(for: diet) }

    private var picksAtMeal: [UsualFood] { Usuals.foods(for: meal, in: picks) }

    /// The foods listed under the search field.
    private var listedPicks: [UsualFood] {
        if editsAmounts { return picksAtMeal }
        let gridIds = Set(grid.map(\.fdcId))
        return picksAtMeal.filter { !gridIds.contains($0.fdcId) }
    }

    private func isPicked(_ food: UsualDayFoods.Food) -> Bool {
        picks.contains { $0.id == UsualDayFoods.usualFood(food, at: meal).id }
    }

    private func toggle(_ food: UsualDayFoods.Food) {
        withAnimation(.snappy) {
            picks = Usuals.toggling(UsualDayFoods.usualFood(food, at: meal), in: picks)
        }
    }

    private func remove(_ usual: UsualFood) {
        withAnimation(.snappy) {
            picks.removeAll { $0.id == usual.id }
        }
    }

    private func setAmount(_ amount: Double, of usual: UsualFood) {
        withAnimation(.snappy) {
            picks = Usuals.settingAmount(amount, of: usual, in: picks)
        }
    }

    private func add(_ result: FdcSearchableFood) {
        guard let food = try? remoteDatabase.getFood(String(result.fdcId)) else { return }
        // The portion and amount the log form would start on: "1 egg" rather than USDA's first
        // listed portion, which can be "1 cup".
        let portions = (try? remoteDatabase.getPortions(food)) ?? []
        let unit = LogPortionDefaults.ordered(portions, foodName: food.name).first ?? .defaultPortion
        let portion = Portion(name: unit.name, amount: LogPortionDefaults.defaultAmount(for: unit), gramWeight: unit.gramWeight)
        let usual = UsualFood(fdcId: result.fdcId, name: food.name, portion: portion, mealTime: meal)
        withAnimation(.snappy) {
            if !picks.contains(where: { $0.id == usual.id }) {
                picks.append(usual)
            }
            searchText = ""
            searchResults = []
        }
        isSearchFocused = false
    }

    private func search(_ query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            searchResults = []
            return
        }
        // Let typing settle before reading the database.
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        let results = (try? remoteDatabase.search(trimmed)) ?? []
        guard !Task.isCancelled else { return }
        searchResults = Array(results.prefix(6))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            MealPicker()
            SearchField()
            if !searchResults.isEmpty {
                SearchResults()
            }
            if !listedPicks.isEmpty {
                PickedList()
            }
            FoodGrid()
        }
        .task(id: searchText) { await search(searchText) }
    }

    @ViewBuilder private func MealPicker() -> some View {
        HStack(spacing: 8) {
            ForEach(UsualDayFoods.meals, id: \.self) { option in
                let count = Usuals.foods(for: option, in: picks).count
                let isSelected = option == meal
                Button {
                    withAnimation(.snappy) { meal = option }
                } label: {
                    VStack(spacing: 2) {
                        Text(UsualDayFoods.label(for: option))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(count == 0 ? " " : "\(count)")
                            .font(.caption2.bold())
                            .contentTransition(.numericText())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.06))
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(UsualDayFoods.label(for: option)), \(count) foods")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder private func SearchField() -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Something else? Search for it", text: $searchText)
                .focused($isSearchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    searchResults = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.06)))
    }

    @ViewBuilder private func SearchResults() -> some View {
        VStack(spacing: 0) {
            ForEach(Array(searchResults.enumerated()), id: \.element.fdcId) { index, result in
                if index > 0 {
                    Divider().padding(.leading, 16)
                }
                Button {
                    add(result)
                } label: {
                    HStack {
                        Text(result.description)
                            .font(.subheadline)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Color.accentColor)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .inCard(backgroundColor: .gray)
    }

    @ViewBuilder private func PickedList() -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(editsAmounts
                 ? "Your usual \(UsualDayFoods.label(for: meal).lowercased())"
                 : "Also at \(UsualDayFoods.label(for: meal).lowercased())")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            ForEach(listedPicks) { usual in
                HStack(spacing: 12) {
                    Text(usual.name)
                        .font(.subheadline)
                        .lineLimit(2)
                    Spacer()
                    if editsAmounts {
                        AmountMenu(usual)
                    }
                    Button {
                        remove(usual)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove \(usual.name)")
                }
            }
        }
    }

    @ViewBuilder private func AmountMenu(_ usual: UsualFood) -> some View {
        Menu {
            ForEach(Usuals.amountOptions(for: usual), id: \.self) { amount in
                let summary = LogPortionDefaults.summary(amount: amount, portionName: usual.portionName)
                Button {
                    setAmount(amount, of: usual)
                } label: {
                    if amount == usual.portionAmount {
                        Label(summary, systemImage: "checkmark")
                    } else {
                        Text(summary)
                    }
                }
            }
        } label: {
            Text(LogPortionDefaults.summary(amount: usual.portionAmount, portionName: usual.portionName))
                .font(.caption.bold())
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.accentColor.opacity(0.15)))
        }
        .accessibilityLabel("Amount for \(usual.name)")
    }

    @ViewBuilder private func FoodGrid() -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(grid) { food in
                let isPicked = isPicked(food)
                Button {
                    toggle(food)
                } label: {
                    VStack(spacing: 4) {
                        Text(food.emoji)
                            .font(.system(size: 30))
                        Text(food.name)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(food.serving)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(isPicked ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(isPicked ? Color.accentColor : Color.clear, lineWidth: 2)
                    )
                    .overlay(alignment: .topTrailing) {
                        if isPicked {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.accentColor)
                                .padding(6)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(food.name), \(food.serving)")
                .accessibilityAddTraits(isPicked ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: picks.count)
    }
}
