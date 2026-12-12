//
//  NutrientLoggerWatchApp.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI

@main
struct NutrientLoggerWatchApp: App {

    init() {
        WatchSession.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchContentView()
                .environment(WatchSession.shared)
        }
        // The phone sent new numbers while the app wasn't running (a complication is on the face).
        .backgroundTask(.watchConnectivity) {
            await WatchSession.shared.finishBackgroundTransfers()
        }
    }
}
