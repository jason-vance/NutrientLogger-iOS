//
//  MacroRingsView.swift
//  Nutrient Logger Watch
//
//  Created by Jason Vance on 12/12/26.
//

import SwiftUI
import WidgetKit

/// Carbs, fat and protein as three rings, outside in, each filling toward its goal. On a tinted
/// watch face the colors give way to the face's tint, with each ring at its own brightness so the
/// three stay apart.
struct MacroRingsView: View {

    let carbs: Double
    let fat: Double
    let protein: Double
    var lineWidth: CGFloat = 5
    var spacing: CGFloat = 1.5

    @Environment(\.widgetRenderingMode) private var renderingMode

    init(carbs: Double, fat: Double, protein: Double, lineWidth: CGFloat = 5, spacing: CGFloat = 1.5) {
        self.carbs = carbs
        self.fat = fat
        self.protein = protein
        self.lineWidth = lineWidth
        self.spacing = spacing
    }

    init(day: WatchAppDay, lineWidth: CGFloat = 5, spacing: CGFloat = 1.5) {
        self.init(
            carbs: day.carbs.progress,
            fat: day.fat.progress,
            protein: day.protein.progress,
            lineWidth: lineWidth,
            spacing: spacing
        )
    }

    var body: some View {
        ZStack {
            ring(progress: carbs, color: WatchStyle.carbs, tintOpacity: 1, inset: 0)
            ring(progress: fat, color: WatchStyle.fat, tintOpacity: 0.75, inset: 1)
            ring(progress: protein, color: WatchStyle.protein, tintOpacity: 0.5, inset: 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Carbs \(WatchStyle.percent(carbs)), fat \(WatchStyle.percent(fat)), protein \(WatchStyle.percent(protein)) of goal")
    }

    private var isFullColor: Bool { renderingMode == .fullColor }

    private func ring(progress: Double, color: Color, tintOpacity: Double, inset: Int) -> some View {
        let padding = CGFloat(inset) * (lineWidth + spacing) + lineWidth / 2
        let fill = min(max(progress, 0), 1)
        return ZStack {
            Circle()
                .stroke(isFullColor ? color.opacity(0.25) : Color.white.opacity(0.15 * tintOpacity), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fill)
                .stroke(isFullColor ? color : Color.white.opacity(tintOpacity), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
        }
        .padding(padding)
    }
}

#Preview {
    MacroRingsView(day: .demo())
        .frame(width: 80, height: 80)
}
