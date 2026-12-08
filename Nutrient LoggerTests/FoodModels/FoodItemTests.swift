//
//  FoodItemTests.swift
//  Nutrient LoggerTests
//
//  Created by Jason Vance on 4/6/25.
//

import Foundation
import Testing

struct FoodItemTests {
    
    @Test public func testApplyPortions() { applyPortions(1, 1, 1, 1, 1) }
    @Test public func testApplyPortions_FoodAmount() { applyPortions(10, 1, 1, 1, 1) }
    @Test public func testApplyPortions_FoodGrams() { applyPortions(1, 10, 1, 1, 0.1) }
    @Test public func testApplyPortions_PortionAmount() { applyPortions(1, 1, 10, 1, 10) }
    @Test public func testApplyPortions_PortionGrams() { applyPortions(1, 10, 1, 1, 0.1) }

    public func applyPortions(_ foodAmount: Double, _ foodGramWeight: Double, _ portionAmount: Double, _ portionGramWeight: Double, _ expected: Double) {
        let protein = Nutrient(
            fdcId: 203,
            fdcNumber: "203",
            name: "Protein",
            unitName: WeightUnit.milligram.name,
            amount: 1
        )

        var proximateNutrients = [Nutrient]()
        proximateNutrients.append(protein)

        var groups = [NutrientGroup]()
        groups.append(NutrientGroup(
            fdcNumber: "951",
            name: "Proximates",
            nutrients: proximateNutrients
        ))

        let baseFood = FoodItem(
            nutrientGroups: groups,
            amount: foodAmount,
            gramWeight: foodGramWeight
        )

        let portion = Portion(
            amount: portionAmount,
            gramWeight: portionGramWeight
        )

        let food = try! baseFood.applyingPortion(portion)
        let proteinAmount = food.nutrientGroups.flatMap { $0.nutrients }[0].amount

        #expect(expected == proteinAmount)
    }

    // MARK: - Reported nutrients

    private func oatmeal() -> FoodItem {
        let magnesium = Nutrient(fdcId: 1090, fdcNumber: "304", name: "Magnesium", unitName: "mg", amount: 27)
        var food = FoodItem(
            nutrientGroups: [NutrientGroup(fdcNumber: "300", name: "Other", nutrients: [magnesium])],
            amount: 1,
            gramWeight: 100
        )
        food.zeroNutrientNumbers = ["418"]  // B12
        return food
    }

    @Test func reportsNutrientsWithAnAmount() {
        #expect(oatmeal().reports(nutrientNumber: "304"))
    }

    @Test func reportsNutrientsListedAsZero() {
        #expect(oatmeal().reports(nutrientNumber: "418"))
    }

    @Test func doesNotReportNutrientsItHasNoDataFor() {
        #expect(!oatmeal().reports(nutrientNumber: "315"))  // manganese
        #expect(!FoodItem(name: "Custom").reports(nutrientNumber: "418"))
    }

    @Test func keepsZeroNutrientsWhenAPortionIsApplied() throws {
        let food = try oatmeal().applyingPortion(Portion(amount: 1, gramWeight: 234))
        #expect(food.reports(nutrientNumber: "418"))
    }

    @Test func decodesWithoutZeroNutrients() throws {
        let json = #"{"id":1,"created":0,"fdcId":1,"name":"Banana","amount":1,"portionName":"","gramWeight":100,"nutrientGroups":[]}"#
        let food = try JSONDecoder().decode(FoodItem.self, from: Data(json.utf8))
        #expect(food.zeroNutrientNumbers == nil)
    }

    @Test func databaseCollectsTheNutrientsListedAsZero() {
        let b12 = FdcNutrient(id: 1178, name: "Vitamin B-12", unitName: "UG", nutrientNumber: "418")
        let iron = FdcNutrient(id: 1089, name: "Iron, Fe", unitName: "MG", nutrientNumber: "303")
        let links: [FdcNutrientLink: FdcNutrient] = [
            FdcNutrientLink(id: 1, fdcId: 1101577, nutrientId: 1178, amount: 0): b12,
            FdcNutrientLink(id: 2, fdcId: 1101577, nutrientId: 1089, amount: 0.68): iron,
        ]
        #expect(BundledFdcDatabase.zeroNutrientNumbers(links) == ["418"])
    }
}
