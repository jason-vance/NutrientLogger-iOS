//
//  WatchAppDemoDay.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

extension WatchAppDay {

    /// A realistic day for the watch's screenshots (`-screenshots`), previews and the
    /// complications' placeholders.
    static func demo(on day: SimpleDate = .today) -> WatchAppDay {
        WatchAppDay(
            day: day,
            calories: .init(amount: 1420, goal: 2000),
            carbs: .init(amount: 160, goal: 250),
            fat: .init(amount: 52, goal: 67),
            protein: .init(amount: 88, goal: 100),
            water: .init(
                grams: 1185,
                goalGrams: 2750,
                unit: "cups",
                quickAmounts: [
                    .init(label: "1 cup", grams: 237),
                    .init(label: "2 cups", grams: 474),
                    .init(label: "4 cups", grams: 946),
                    .init(label: "1.5 cups", grams: 355.5),
                ]
            ),
            vitamins: [
                .init(id: "320", name: "Vitamin A", amount: 610, unit: "μg", target: 900, isDietGap: false),
                .init(id: "401", name: "Vitamin C", amount: 82, unit: "mg", target: 90, isDietGap: false),
                .init(id: "328", name: "Vitamin D", amount: 4, unit: "μg", target: 15, isDietGap: true),
                .init(id: "323", name: "Vitamin E", amount: 9.5, unit: "mg", target: 15, isDietGap: false),
                .init(id: "430", name: "Vitamin K", amount: 104, unit: "μg", target: 120, isDietGap: false),
                .init(id: "418", name: "Vitamin B12", amount: 2.1, unit: "μg", target: 2.4, isDietGap: false),
            ],
            minerals: [
                .init(id: "301", name: "Calcium", amount: 780, unit: "mg", target: 1000, isDietGap: false),
                .init(id: "303", name: "Iron", amount: 11, unit: "mg", target: 8, isDietGap: false),
                .init(id: "304", name: "Magnesium", amount: 248, unit: "mg", target: 400, isDietGap: true),
                .init(id: "306", name: "Potassium", amount: 2300, unit: "mg", target: 3400, isDietGap: false),
                .init(id: "309", name: "Zinc", amount: 8.2, unit: "mg", target: 11, isDietGap: false),
            ],
            gapIds: ["328", "304", "323"],
            usualMeals: [
                .init(mealTime: "Breakfast", foodNames: ["Greek yogurt", "Blueberries", "Granola"], calories: 420, isLoggedToday: true),
                .init(mealTime: "Lunch", foodNames: ["Turkey sandwich", "Apple"], calories: 560, isLoggedToday: false),
                .init(mealTime: "Afternoon Snack", foodNames: ["Almonds"], calories: 170, isLoggedToday: false),
                .init(mealTime: "Dinner", foodNames: ["Salmon", "Brown rice", "Broccoli"], calories: 640, isLoggedToday: false),
            ]
        )
    }
}
