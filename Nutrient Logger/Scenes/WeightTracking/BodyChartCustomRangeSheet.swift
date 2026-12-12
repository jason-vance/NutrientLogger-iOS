//
//  BodyChartCustomRangeSheet.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI

/// The Body charts' custom range: a first and last day, saved as `SimpleDate` raw values.
struct BodyChartCustomRangeSheet: View {

    @Environment(\.dismiss) private var dismiss

    @Binding var startRaw: Int
    @Binding var endRaw: Int

    @State private var start: Date = .now
    @State private var end: Date = .now

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("From", selection: $start, in: ...end, displayedComponents: .date)
                DatePicker("To", selection: $end, in: start...Date.now, displayedComponents: .date)
            }
            .navigationTitle("Custom Range")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        save()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .onAppear(perform: load)
    }

    /// The saved range, or the last month.
    private func load() {
        let today = SimpleDate.today
        let savedStart = startRaw > 0 ? SimpleDate(rawValue: UInt32(startRaw)) : nil
        let savedEnd = endRaw > 0 ? SimpleDate(rawValue: UInt32(endRaw)) : nil
        start = (savedStart ?? today.adding(months: -1)).toDate() ?? .now
        end = (savedEnd ?? today).toDate() ?? .now
        // Saved now, so the chart shows a range even if the sheet is swiped away.
        save()
    }

    private func save() {
        startRaw = SimpleDate(date: start).map { Int($0) } ?? 0
        endRaw = SimpleDate(date: max(end, start)).map { Int($0) } ?? 0
    }
}

#Preview {
    BodyChartCustomRangeSheet(startRaw: .constant(0), endRaw: .constant(0))
}
