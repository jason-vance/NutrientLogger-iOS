//
//  WatchContentView.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import Combine
import SwiftUI

/// Three pages, scrolled with the Digital Crown: Today, Water, Usual Meals.
struct WatchContentView: View {

    @Environment(WatchSession.self) private var session
    @Environment(\.scenePhase) private var scenePhase

    /// Screenshots open on a page with `-watchScreen water|meals|nutrients`.
    @State private var page = WatchSession.isDemo ? UserDefaults.standard.string(forKey: "watchScreen") ?? "today" : "today"

    var body: some View {
        NavigationStack {
            if let day = session.day {
                if page == "nutrients" {
                    NutrientListView(day: day)
                } else {
                    TabView(selection: $page) {
                        TodayView(day: day).tag("today")
                        WaterView(day: day).tag("water")
                        UsualMealsView(day: day).tag("meals")
                    }
                    .tabViewStyle(.verticalPage)
                }
            } else {
                WaitingForPhoneView()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { session.refreshToday() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            session.refreshToday()
        }
    }
}

/// Before the phone has sent anything.
struct WaitingForPhoneView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image(systemName: "iphone")
                    .font(.title)
                    .foregroundStyle(.secondary)
                Text("Open Nutrient Logger on your iPhone")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                Text("Your day shows here once your iPhone sends it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal)
        }
        .navigationTitle("Nutrient Logger")
    }
}

#Preview {
    WatchContentView()
        .environment(WatchSession.shared)
}
