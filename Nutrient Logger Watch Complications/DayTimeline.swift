//
//  DayTimeline.swift
//  Nutrient Logger Watch Complications
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// A complication's moment: the watch's day as of `date`, or nil before the phone has sent one.
struct DayEntry: TimelineEntry {
    let date: Date
    let day: WatchAppDay?
}

/// Every complication but the single nutrient one: the watch app's saved day now, and zero from
/// midnight. The watch app reloads the timelines whenever a new day arrives or the user logs.
struct DayProvider: TimelineProvider {

    func placeholder(in context: Context) -> DayEntry {
        DayEntry(date: .now, day: .demo())
    }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        let day = context.isPreview ? WatchAppDay.demo() : WatchAppDayStore().load().display(on: .today)
        completion(DayEntry(date: .now, day: day ?? .demo()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let entries = WatchAppDayStore().load().timeline(from: .now).map { DayEntry(date: $0.date, day: $0.day) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

extension View {
    /// The Smart Stack shows rectangular complications on this tint; watch faces leave it out.
    func complicationBackground(_ color: Color) -> some View {
        containerBackground(color.gradient.opacity(0.35), for: .widget)
    }
}

/// Before the phone has sent a day.
struct NoDayText: View {
    var body: some View {
        Text("Open on iPhone")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }
}
