//
//  WatchAppDay.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

/// Today's numbers as the iPhone sends them to the Apple Watch. The phone keeps the only food log
/// and works out every goal; the watch shows this and asks the phone to log. Plain values, so the
/// watch app and its complications need none of the phone's food database.
///
/// Shared by the iPhone app, the watch app and the watch complications.
struct WatchAppDay: Codable, Equatable, Sendable {

    /// An amount and the goal it's measured against.
    struct Goal: Codable, Equatable, Sendable {
        var amount: Double
        var goal: Double

        /// 0.62 for 62% of the goal; 0 when there's no goal.
        var progress: Double { goal > 0 ? amount / goal : 0 }
    }

    /// A vitamin or mineral from the Nutrition tab, with the user's target worked out on the phone.
    struct Nutrient: Codable, Equatable, Sendable, Identifiable, Hashable {
        /// The FDC nutrient number, e.g. "328" for vitamin D.
        var id: String
        var name: String
        var amount: Double
        /// "mg", "µg", "g".
        var unit: String
        /// The recommended amount or the user's own target, in `unit`. 0 when there's none.
        var target: Double
        /// One of the nutrients the user's diet tends to run short on.
        var isDietGap: Bool

        var progress: Double? { target > 0 ? amount / target : nil }

        /// "62%", or "–" without a target.
        var percentText: String {
            guard let progress else { return "–" }
            return "\(Int((progress * 100).rounded()))%"
        }

        /// "248 of 400 mg", or "248 mg" without a target.
        var amountText: String {
            let amountText = Self.number(amount)
            guard target > 0 else { return "\(amountText) \(unit)" }
            return "\(amountText) of \(Self.number(target)) \(unit)"
        }

        /// One to three characters for a round complication: "D", "B12", "Mg".
        var shortName: String { Self.shortNames[id] ?? String(name.prefix(3)) }

        /// Vitamins by letter (K1 so it isn't potassium's K), minerals by chemical symbol.
        private static let shortNames: [String: String] = [
            "320": "A", "404": "B1", "405": "B2", "406": "B3", "410": "B5", "415": "B6",
            "416": "B7", "417": "B9", "435": "B9", "418": "B12", "401": "C", "328": "D",
            "323": "E", "430": "K1", "421": "Cho",
            "301": "Ca", "312": "Cu", "303": "Fe", "304": "Mg", "315": "Mn", "305": "P",
            "306": "K", "317": "Se", "307": "Na", "309": "Zn",
        ]

        private static func number(_ value: Double) -> String {
            value >= 10 || value == 0
                ? value.formatted(.number.precision(.fractionLength(0)))
                : value.formatted(.number.precision(.fractionLength(0...1)))
        }
    }

    struct Water: Codable, Equatable, Sendable {
        /// A one-tap amount from the phone's water screen: "1 cup" logs 237 g.
        struct QuickAmount: Codable, Equatable, Sendable, Identifiable, Hashable {
            var label: String
            var grams: Double
            var id: String { label }
        }

        var grams: Double
        var goalGrams: Double
        /// The user's water unit: "cups", "fl oz" or "mL".
        var unit: String
        var quickAmounts: [QuickAmount]

        var progress: Double { goalGrams > 0 ? grams / goalGrams : 0 }
    }

    /// A meal the user has usual foods for, which the watch can log in one tap.
    struct UsualMeal: Codable, Equatable, Sendable, Identifiable, Hashable {
        /// The meal time's name as the phone stores it: "Breakfast", "Afternoon Snack".
        var mealTime: String
        var foodNames: [String]
        var calories: Double
        /// Something is already logged at this meal today.
        var isLoggedToday: Bool

        var id: String { mealTime }
    }

    var day: SimpleDate
    var calories: Goal
    var carbs: Goal
    var fat: Goal
    var protein: Goal
    var water: Water
    var vitamins: [Nutrient]
    var minerals: [Nutrient]
    /// The day's biggest gaps, lowest first. Empty until something is logged.
    var gapIds: [String]
    var usualMeals: [UsualMeal]
    /// When the phone built this day, so the watch never swaps a newer day for an older one.
    var sentAt: Date
    /// The watch's latest requests that this day already includes, so the watch stops adding
    /// them on top.
    var handledRequestIds: [UUID]

    init(
        day: SimpleDate,
        calories: Goal,
        carbs: Goal,
        fat: Goal,
        protein: Goal,
        water: Water,
        vitamins: [Nutrient],
        minerals: [Nutrient],
        gapIds: [String],
        usualMeals: [UsualMeal],
        sentAt: Date = .now,
        handledRequestIds: [UUID] = []
    ) {
        self.day = day
        self.calories = calories
        self.carbs = carbs
        self.fat = fat
        self.protein = protein
        self.water = water
        self.vitamins = vitamins
        self.minerals = minerals
        self.gapIds = gapIds
        self.usualMeals = usualMeals
        self.sentAt = sentAt
        self.handledRequestIds = handledRequestIds
    }

    var nutrients: [Nutrient] { vitamins + minerals }

    var gaps: [Nutrient] {
        gapIds.compactMap { id in nutrients.first { $0.id == id } }
    }

    func nutrient(withId id: String) -> Nutrient? {
        nutrients.first { $0.id == id }
    }

    /// The diet's usual gaps first, then the rest in the Nutrition tab's order: the choices for a
    /// single-nutrient complication.
    var nutrientChoices: [Nutrient] {
        nutrients.filter(\.isDietGap) + nutrients.filter { !$0.isDietGap }
    }

    // MARK: - Another day

    /// This day as it should show on `day`: unchanged on its own day, and with every amount at
    /// zero on any other, so the watch never shows yesterday's totals as today's. Goals, targets
    /// and usual meals carry over.
    func showing(_ day: SimpleDate) -> WatchAppDay {
        guard day != self.day else { return self }
        var zeroed = self
        zeroed.day = day
        zeroed.calories.amount = 0
        zeroed.carbs.amount = 0
        zeroed.fat.amount = 0
        zeroed.protein.amount = 0
        zeroed.water.grams = 0
        zeroed.vitamins = vitamins.map { var nutrient = $0; nutrient.amount = 0; return nutrient }
        zeroed.minerals = minerals.map { var nutrient = $0; nutrient.amount = 0; return nutrient }
        zeroed.gapIds = []
        zeroed.usualMeals = usualMeals.map { var meal = $0; meal.isLoggedToday = false; return meal }
        return zeroed
    }

    /// What the watch shows right after asking the phone to log, before the phone's new numbers
    /// come back: water adds its grams, and a usual meal adds its calories.
    func applying(_ request: WatchAppRequest) -> WatchAppDay {
        var day = showing(request.day)
        switch request.action {
        case .logWater(let grams):
            day.water.grams += grams
        case .logUsualMeal(let mealTime):
            guard let index = day.usualMeals.firstIndex(where: { $0.mealTime == mealTime }) else { return day }
            day.calories.amount += day.usualMeals[index].calories
            day.usualMeals[index].isLoggedToday = true
        }
        return day
    }

    // MARK: - Sending

    /// The key the day travels under in WatchConnectivity dictionaries.
    static let transferKey = "watchAppDay"

    func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }

    static func decoded(from data: Data) throws -> WatchAppDay {
        try JSONDecoder().decode(WatchAppDay.self, from: data)
    }

    /// The day in a WatchConnectivity dictionary, or nil when there's none or it can't be read.
    static func from(_ dictionary: [String: Any]) -> WatchAppDay? {
        guard let data = dictionary[transferKey] as? Data else { return nil }
        return try? decoded(from: data)
    }

    func dictionary() -> [String: Any] {
        guard let data = try? encoded() else { return [:] }
        return [Self.transferKey: data]
    }
}

// MARK: - Complication text

/// Text short enough for watch complications. The tightest spots: the ends of a corner's curved
/// gauge hold about three characters (4.8 build 108 cut "1,420" and "2,000" to "1,4…" and "2,…" on
/// a 45mm Series 9), a corner's curved label about ten, and an inline complication on a round face
/// about sixteen. So no thousands separators, and long nutrient names shortened.
enum ComplicationText {

    /// A whole number with no thousands separator, which costs a character: "1420".
    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)).grouping(.never))
    }

    /// "1420/2000 kcal"
    static func calories(_ calories: WatchAppDay.Goal) -> String {
        "\(number(calories.amount))/\(number(calories.goal)) kcal"
    }

    /// Water in the user's unit, to a tenth for cups: "5", "11.6", "2750".
    static func waterAmount(_ grams: Double, unit: String) -> String {
        let unit = WaterUnit(rawValue: unit) ?? .cups
        let amount = unit.fromGrams(grams)
        return amount.formatted(.number.precision(.fractionLength(0...(unit == .cups ? 1 : 0))).grouping(.never))
    }

    /// "5/11.6 cups"
    static func water(_ water: WatchAppDay.Water) -> String {
        "\(waterAmount(water.grams, unit: water.unit))/\(waterAmount(water.goalGrams, unit: water.unit)) \(water.unit)"
    }

    /// A nutrient's name in at most ten characters: "Magnesium", "Vitamin B12" → "Vit B12",
    /// "Pantothenic Acid" → "B5".
    static func name(of nutrient: WatchAppDay.Nutrient) -> String {
        if nutrient.name.count <= 10 { return nutrient.name }
        if nutrient.name.hasPrefix("Vitamin ") { return "Vit " + nutrient.name.dropFirst("Vitamin ".count) }
        return nutrient.shortName
    }

    /// "Magnesium 62%"
    static func nutrient(_ nutrient: WatchAppDay.Nutrient) -> String {
        "\(name(of: nutrient)) \(nutrient.percentText)"
    }
}
