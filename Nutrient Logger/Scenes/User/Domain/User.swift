//
//  User.swift
//  User
//
//  Created by Jason Vance on 8/14/21.
//

import Foundation

struct User: Codable {

    public var gender: Gender = Gender.unknown
    public var birthdate: SimpleDate? = nil
    public var heightCm: Double? = nil

    public var calorieGoal: Double? = nil
    public var carbsGoalGrams: Double? = nil
    public var fatGoalGrams: Double? = nil
    public var proteinGoalGrams: Double? = nil
    public var waterGoalGrams: Double? = nil
    public var micronutrientGoals: [String: Double] = [:]
    /// Custom upper limits, keyed by nutrient FDC number, in the same unit the RDI library
    /// reports for that nutrient. Overrides the library's tolerable upper intake level.
    public var micronutrientUpperLimits: [String: Double] = [:]

    /// The diet and focus the user picked during onboarding personalization. Persisted for reuse
    /// (deficiency insights, future diet "modes") beyond the one-time nutrient reordering they drive.
    public var dietPreset: NutritionDietPreset? = nil
    public var nutritionConcern: NutritionConcern? = nil
    /// How many meals make a full day of logging for this user (see `FullLoggingDay`). Three for
    /// anyone who was never asked.
    public var mealsPerDay: MealsPerDay = .default
    /// The foods the user eats on a normal day, by meal (see `Usuals`). Empty for anyone who
    /// installed before 4.8 until they build theirs.
    public var usuals: [UsualFood] = []
    /// The supplements taken most days, logged together from the Nutrition tab (see
    /// `Supplements`). Empty until the user adds one.
    public var supplementStack: [SupplementDose] = []

    enum CodingKeys: String, CodingKey {
        case gender, birthdate, heightCm
        case calorieGoal, carbsGoalGrams, fatGoalGrams, proteinGoalGrams, waterGoalGrams
        case micronutrientGoals, micronutrientUpperLimits
        case dietPreset, nutritionConcern, mealsPerDay, usuals, supplementStack
    }

    init(
        gender: Gender = .unknown,
        birthdate: SimpleDate? = nil,
        heightCm: Double? = nil,
        calorieGoal: Double? = nil,
        carbsGoalGrams: Double? = nil,
        fatGoalGrams: Double? = nil,
        proteinGoalGrams: Double? = nil,
        waterGoalGrams: Double? = nil,
        micronutrientGoals: [String: Double] = [:],
        micronutrientUpperLimits: [String: Double] = [:],
        dietPreset: NutritionDietPreset? = nil,
        nutritionConcern: NutritionConcern? = nil,
        mealsPerDay: MealsPerDay = .default,
        usuals: [UsualFood] = [],
        supplementStack: [SupplementDose] = []
    ) {
        self.gender = gender
        self.birthdate = birthdate
        self.heightCm = heightCm
        self.calorieGoal = calorieGoal
        self.carbsGoalGrams = carbsGoalGrams
        self.fatGoalGrams = fatGoalGrams
        self.proteinGoalGrams = proteinGoalGrams
        self.waterGoalGrams = waterGoalGrams
        self.micronutrientGoals = micronutrientGoals
        self.micronutrientUpperLimits = micronutrientUpperLimits
        self.dietPreset = dietPreset
        self.nutritionConcern = nutritionConcern
        self.mealsPerDay = mealsPerDay
        self.usuals = usuals
        self.supplementStack = supplementStack
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        gender = try container.decodeIfPresent(Gender.self, forKey: .gender) ?? .unknown
        birthdate = try container.decodeIfPresent(SimpleDate.self, forKey: .birthdate)
        heightCm = try container.decodeIfPresent(Double.self, forKey: .heightCm)
        calorieGoal = try container.decodeIfPresent(Double.self, forKey: .calorieGoal)
        carbsGoalGrams = try container.decodeIfPresent(Double.self, forKey: .carbsGoalGrams)
        fatGoalGrams = try container.decodeIfPresent(Double.self, forKey: .fatGoalGrams)
        proteinGoalGrams = try container.decodeIfPresent(Double.self, forKey: .proteinGoalGrams)
        waterGoalGrams = try container.decodeIfPresent(Double.self, forKey: .waterGoalGrams)
        micronutrientGoals = try container.decodeIfPresent([String: Double].self, forKey: .micronutrientGoals) ?? [:]
        micronutrientUpperLimits = try container.decodeIfPresent([String: Double].self, forKey: .micronutrientUpperLimits) ?? [:]
        dietPreset = try container.decodeIfPresent(NutritionDietPreset.self, forKey: .dietPreset)
        nutritionConcern = try container.decodeIfPresent(NutritionConcern.self, forKey: .nutritionConcern)
        mealsPerDay = try container.decodeIfPresent(MealsPerDay.self, forKey: .mealsPerDay) ?? .default
        usuals = try container.decodeIfPresent([UsualFood].self, forKey: .usuals) ?? []
        supplementStack = try container.decodeIfPresent([SupplementDose].self, forKey: .supplementStack) ?? []
    }

    /// This user with the usuals and supplement stack of `latest`. Screens that hold a copy of the
    /// user while open (Profile, Nutrition Settings) never edit those lists, but they can change
    /// elsewhere meanwhile, so saving the copy keeps the latest ones instead of putting back old ones.
    func keepingLists(from latest: User) -> User {
        var user = self
        user.usuals = latest.usuals
        user.supplementStack = latest.supplementStack
        return user
    }

    public func getUserAge() -> TimeInterval? {
        guard let birthdate = birthdate?.toDate() else { return nil }
        return Date.now.timeIntervalSince(birthdate)
    }

    /// Whether the user has supplied the personal details needed to personalize nutrient targets
    /// (sex, birthdate, and height). Drives the "set up your profile" reminder and Profile tab badge.
    public var isProfileComplete: Bool {
        gender != .unknown && birthdate != nil && heightCm != nil
    }

    public static let sample: User = .init(
        gender: .male,
        birthdate: .init(year: 1987, month: 6, day: 16),
        heightCm: 180
    )
}

extension User: Equatable { }
