//
//  SupplementStackSheet.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import SwiftData
import SwinjectAutoregistration

/// The daily supplement stack. From the Nutrition tab's Supplements card it logs the stack in one
/// tap: each supplement starts ticked at its usual dose, and an unticked one or a changed dose is
/// for this log only. From Nutrition Settings (no `logDate`) it only manages the stack, and a dose
/// changed there is the new usual one. Either way, supplements can be added, taken out (swipe)
/// and made from here.
struct SupplementStackSheet: View {

    /// The day to log to. Nil when opened from Nutrition Settings to manage the stack.
    let logDate: SimpleDate?
    /// After the supplements are saved, so the day's summary can be brought up to date.
    var onLogged: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var customFoodDatabase: CustomFoodDatabase
    @Inject private var userService: UserService
    @Inject private var engagementAnalytics: EngagementAnalytics

    @State private var stack: [SupplementDose] = []
    @State private var didLoad = false
    /// Unticked for this log only.
    @State private var skipped: Set<Int> = []
    /// Doses changed for this log only.
    @State private var doseOverrides: [Int: Double] = [:]
    @State private var showNewSupplement = false

    private var isLogging: Bool { logDate != nil }

    private var items: [(food: CustomFood, dose: SupplementDose)] {
        Supplements.items(in: stack, foods: customFoodDatabase.foods)
    }

    private var others: [CustomFood] {
        Supplements.others(in: stack, foods: customFoodDatabase.foods)
    }

    private var includedItems: [(food: CustomFood, doses: Double)] {
        items
            .filter { !skipped.contains($0.food.customFoodId) }
            .map { ($0.food, doses(for: $0.food.customFoodId, usual: $0.dose.doses)) }
    }

    private func doses(for id: Int, usual: Double) -> Double {
        isLogging ? (doseOverrides[id] ?? usual) : usual
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        stack = userService.currentUser.supplementStack
    }

    private func saveStack() {
        let stack = self.stack
        Task { await userService.saveSupplementStack(stack) }
    }

    private func setDoses(_ doses: Double, for id: Int) {
        if isLogging {
            doseOverrides[id] = doses
            skipped.remove(id)
        } else {
            stack = Supplements.setting(doses: doses, for: id, in: stack)
            saveStack()
        }
    }

    private func add(_ id: Int) {
        withAnimation(.snappy) {
            stack = Supplements.adding(id, to: stack)
        }
        saveStack()
    }

    private func remove(_ id: Int) {
        withAnimation(.snappy) {
            stack = Supplements.removing(id, from: stack)
        }
        skipped.remove(id)
        doseOverrides.removeValue(forKey: id)
        saveStack()
    }

    private func log() {
        guard let logDate else { return }
        let foodSaver = FoodSaver.forConsumedFoods(modelContext: modelContext)
        var loggedCount = 0
        for item in includedItems {
            var food = item.food.toFoodItem()
            food.dateLogged = logDate
            food.mealTime = .supplements
            let portion = Portion(name: item.food.servingUnit, amount: item.doses, gramWeight: item.food.servingGramWeight)
            do {
                // Through the same saver as any other log, so each one logs `food_logged`.
                try foodSaver.saveFoodItem(food, portion)
                loggedCount += 1
            } catch {
                print("Failed to log supplement \(item.food.customFoodId): \(error.localizedDescription)")
            }
        }
        try? modelContext.save()
        engagementAnalytics.supplementsLogged(count: loggedCount)
        Haptics.success()
        onLogged()
        dismiss()
    }

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty && others.isEmpty {
                    EmptySection()
                }
                if !items.isEmpty {
                    StackSection()
                }
                if !others.isEmpty {
                    OthersSection()
                }
                Section {
                    Button {
                        showNewSupplement = true
                    } label: {
                        Label("New supplement", systemImage: "plus.circle")
                    }
                }
            }
            .navigationTitle(isLogging ? "Your supplements" : "Your Supplements")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(isLogging ? "Cancel" : "Done") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let logDate {
                    LogActionButton(
                        title: Supplements.logButtonTitle(count: includedItems.count),
                        detail: "\(MealTime.supplements.rawValue) · \(logDate.formatted())",
                        isEnabled: !includedItems.isEmpty,
                        action: log
                    )
                }
            }
            .onAppear(perform: loadIfNeeded)
            .sheet(isPresented: $showNewSupplement) {
                NavigationStack {
                    CreateCustomFoodView(startsAsSupplement: true) { food in
                        if food.isSupplement { add(food.customFoodId) }
                    }
                }
                .environmentObject(customFoodDatabase)
            }
        }
        .presentationDetents(isLogging ? [.medium, .large] : [.large])
    }

    @ViewBuilder private func EmptySection() -> some View {
        Section {
            Text("Add the vitamins and supplements you take, with the amounts on their labels. Then log them all in one tap, and see how much of each nutrient comes from food and how much from supplements.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private func StackSection() -> some View {
        Section {
            ForEach(items, id: \.food.customFoodId) { item in
                StackRow(item.food, usualDoses: item.dose.doses)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            remove(item.food.customFoodId)
                        } label: {
                            Label("Take out", systemImage: "minus.circle")
                        }
                    }
            }
        } header: {
            Text("Daily stack")
        } footer: {
            Text(isLogging
                 ? "Untick anything you skipped today. A dose changed here is for today only; change your usual doses in Nutrition Settings → Your Supplements. Swipe to take one out of the stack."
                 : "Logged together from the Supplements card on the Nutrition tab. Swipe to take one out.")
        }
    }

    @ViewBuilder private func OthersSection() -> some View {
        Section("Your other supplements") {
            ForEach(others) { food in
                HStack {
                    Text(food.name)
                    Spacer()
                    Button {
                        add(food.customFoodId)
                    } label: {
                        Label("Add to stack", systemImage: "plus.circle.fill")
                            .labelStyle(.iconOnly)
                            .font(.title3)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Add \(food.name) to your daily stack")
                }
            }
        }
    }

    @ViewBuilder private func StackRow(_ food: CustomFood, usualDoses: Double) -> some View {
        let id = food.customFoodId
        let isIncluded = !skipped.contains(id)
        let doses = doses(for: id, usual: usualDoses)
        HStack(spacing: 12) {
            if isLogging {
                Button {
                    withAnimation(.snappy) {
                        if isIncluded { skipped.insert(id) } else { skipped.remove(id) }
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: isIncluded ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isIncluded ? Color.accentColor : .secondary)
                            .contentTransition(.symbolEffect(.replace))
                        Text(food.name)
                            .lineLimit(2)
                            .foregroundStyle(isIncluded ? Color.primary : .secondary)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(food.name)
                .accessibilityAddTraits(isIncluded ? .isSelected : [])
            } else {
                Text(food.name)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }

            Menu {
                ForEach(Supplements.doseOptions(including: doses), id: \.self) { option in
                    let text = Supplements.doseText(option, unit: food.servingUnit)
                    Button {
                        setDoses(option, for: id)
                    } label: {
                        if option == doses {
                            Label(text, systemImage: "checkmark")
                        } else {
                            Text(text)
                        }
                    }
                }
            } label: {
                Text(Supplements.doseText(doses, unit: food.servingUnit))
                    .font(.caption.bold())
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.accentColor.opacity(doses != usualDoses ? 0.3 : 0.15)))
            }
            .accessibilityLabel("Dose of \(food.name)")
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(UserService.self) { MockUserService(currentUser: .sample) }
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }

    Color.clear.sheet(isPresented: .constant(true)) {
        SupplementStackSheet(logDate: .today)
            .environmentObject(CustomFoodDatabase.shared)
    }
}
