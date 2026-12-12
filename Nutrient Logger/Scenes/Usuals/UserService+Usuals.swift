//
//  UserService+Usuals.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import Foundation

extension UserService {

    /// Saves the usuals with the user profile and tells the Nutrition tab to offer them.
    func saveUsuals(_ usuals: [UsualFood]) async {
        var user = currentUser
        guard user.usuals != usuals else { return }
        user.usuals = usuals
        do {
            try await save(user: user)
        } catch {
            print("Failed to save usuals: \(error.localizedDescription)")
        }
        await MainActor.run {
            UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: Usuals.changedAtKey)
        }
    }
}
