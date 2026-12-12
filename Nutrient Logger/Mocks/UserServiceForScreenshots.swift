//
//  UserServiceForScreenshots.swift
//  UserServiceForScreenshots
//
//  Created by Jason Vance on 9/21/21.
//

import Foundation

class UserServiceForScreenshots: UserService {
    public var currentUser: User {
        User(
            gender: .female,
            birthdate: .init(year: 1988, month: 5, day: 15),
            heightCm: 168,
            calorieGoal: 1700,
            carbsGoalGrams: 200,
            fatGoalGrams: 55,
            proteinGoalGrams: 100,
            // Set by the -screenshotDiet launch option (see ScreenshotScene).
            dietPreset: UserDefaults.standard.string(forKey: "screenshotDiet").flatMap(NutritionDietPreset.init(rawValue:)),
            supplementStack: Self.supplementStack
        )
    }

    /// The `supplementStack` screenshot scene's stack, from `ScreenshotScene.sampleSupplements`:
    /// everything but zinc, which shows under "Your other supplements". Read from the launch
    /// option directly, since the test target compiles this file without ScreenshotScene.
    private static var supplementStack: [SupplementDose] {
        guard UserDefaults.standard.string(forKey: "screenshotScene") == "supplementStack" else { return [] }
        return [
            SupplementDose(customFoodId: -9001, doses: 1),
            SupplementDose(customFoodId: -9002, doses: 2),
            SupplementDose(customFoodId: -9003, doses: 1),
        ]
    }

    public func save(user: User) async throws {}
}
