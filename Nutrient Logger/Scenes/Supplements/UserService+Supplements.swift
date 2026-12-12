//
//  UserService+Supplements.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Foundation

extension UserService {

    /// Saves the daily supplement stack with the user profile and tells the Nutrition tab.
    func saveSupplementStack(_ stack: [SupplementDose]) async {
        var user = currentUser
        guard user.supplementStack != stack else { return }
        user.supplementStack = stack
        do {
            try await save(user: user)
        } catch {
            print("Failed to save the supplement stack: \(error.localizedDescription)")
        }
        await MainActor.run {
            UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: Supplements.changedAtKey)
        }
    }
}
