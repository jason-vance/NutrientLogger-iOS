//
//  MealTime.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/7/25.
//

import Foundation

enum MealTime: String {
    case none = "No Meal Time"
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case morningSnack = "Morning Snack"
    case afternoonSnack = "Afternoon Snack"
    case eveningSnack = "Evening Snack"
    /// Vitamins and other supplements, logged from the daily stack. Not a meal: it isn't in
    /// `validFields`, doesn't count toward a full day, and only gets a card on the Nutrition tab
    /// when the user takes supplements.
    case supplements = "Supplements"

    /// False for supplements, which never count as a meal (full days, meal reminders).
    var isMeal: Bool { self != .supplements }

    var order: Int {
        switch self {
        case .breakfast:
            return 1
        case .morningSnack:
            return 2
        case .lunch:
            return 3
        case .afternoonSnack:
            return 4
        case .dinner:
            return 5
        case .eveningSnack:
            return 6
        case .supplements:
            return 7
        case .none:
            return 8
        }
    }
    
    static let validFields: [MealTime] = [
        .breakfast, .morningSnack, .lunch, .afternoonSnack, .dinner, .eveningSnack
    ]

    static func forCurrentTime(now: Date = .now) -> MealTime {
        let hour = Calendar.current.component(.hour, from: now)
        switch hour {
        case 0..<10:   return .breakfast
        case 10..<12:  return .morningSnack
        case 12..<14:  return .lunch
        case 14..<17:  return .afternoonSnack
        case 17..<20:  return .dinner
        default:       return .eveningSnack
        }
    }
}

extension MealTime: Codable {}

extension MealTime: Comparable {
    
    static func < (lhs: MealTime, rhs: MealTime) -> Bool {
        lhs.order < rhs.order
    }
}
