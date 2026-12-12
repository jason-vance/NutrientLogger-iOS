//
//  OnboardingPremiumPreviewView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/11/26.
//

import SwiftUI

/// Onboarding step between the usual-day result and the paywall. One day is a clue, a week is an
/// answer: it asks whether the biggest gap is there every day, shows the user's day as the one
/// real bar of a week, the other six locked, and says what the Weekly Nutrient Watch does.
struct OnboardingPremiumPreviewView: View {

    let report: UsualDayReport
    let onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRevealed = false

    /// Made-up heights for the locked days, so the week looks like a week.
    private static let lockedHeights: [Double] = [0.62, 0.34, 0.85, 0.48, 0.71, 0.4]

    /// "You", then the next six days' short names: "Tue", "Wed"…
    private static var dayLabels: [String] {
        let symbols = Calendar.current.shortWeekdaySymbols
        let today = Calendar.current.component(.weekday, from: .now) - 1
        return ["You"] + (1...6).map { symbols[(today + $0) % symbols.count] }
    }

    /// The user's bar: the top gap's share of its goal, or a full bar when nothing ran short.
    private var yourHeight: Double {
        guard let topGap = report.topGap else { return 1 }
        return min(1, max(0.04, topGap.percentOfGoal))
    }

    private var chartTitle: String {
        guard let topGap = report.topGap else { return "Vitamins and minerals · % of goal" }
        return "\(topGap.name) · % of goal"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("IS THIS A PATTERN?")
                        .font(.caption.bold())
                        .foregroundStyle(Color.accentColor)
                    Text(report.previewQuestion)
                        .font(.title.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    Text("One day is a clue. A week is an answer.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                WeekChart()

                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 20)
                    Text("The Weekly Nutrient Watch tells you which gaps keep coming back, names the foods that close them, and turns them green when you do.")
                        .font(.subheadline)
                        .foregroundStyle(Color.primary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .readableContentWidth()
        .onboardingActionBar {
            LogActionButton(title: "Track it this week", detail: nil, isEnabled: true, reservesDetailLine: true, action: onContinue)
        }
        .onAppear { isRevealed = true }
    }

    @ViewBuilder private func WeekChart() -> some View {
        let labels = Self.dayLabels
        let chartHeight: CGFloat = 160
        VStack(alignment: .leading, spacing: 12) {
            Text(chartTitle)
                .font(.subheadline.bold())
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(0..<7, id: \.self) { index in
                    let isYours = index == 0
                    let height = isYours ? yourHeight : Self.lockedHeights[index - 1]
                    VStack(spacing: 6) {
                        if isYours, let topGap = report.topGap {
                            Text("\(Int((topGap.percentOfGoal * 100).rounded()))%")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                        }
                        RoundedRectangle(cornerRadius: 6)
                            .fill(isYours ? AnyShapeStyle(Color.orange.gradient) : AnyShapeStyle(Color.gray.opacity(0.35)))
                            .frame(height: chartHeight * (isRevealed ? height : 0))
                            .blur(radius: isYours ? 0 : 3)
                            .animation(reduceMotion ? nil : .spring(duration: 0.7, bounce: 0.15).delay(isYours ? 0.2 : 0.4 + Double(index) * 0.05), value: isRevealed)
                        Text(labels[index])
                            .font(.caption2.weight(isYours ? .bold : .regular))
                            .foregroundStyle(isYours ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: chartHeight + 44, alignment: .bottom)
            .overlay {
                // Over the six locked days.
                GeometryReader { geometry in
                    Image(systemName: "lock.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                        .position(x: geometry.size.width * (4.0 / 7.0) + 5, y: geometry.size.height / 2)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(report.topGap.map {
                "Your usual day: \($0.name) at \(Int(($0.percentOfGoal * 100).rounded())) percent of goal. The other six days are locked."
            } ?? "Your usual day. The other six days are locked.")
        }
        .padding()
        .inCard(backgroundColor: .gray)
    }
}

#Preview {
    ZStack {
        Color(.systemBackground).ignoresSafeArea()
        OnboardingPremiumPreviewView(
            report: UsualDayReport(gaps: [
                .init(id: FdcNutrientGroupMapper.NutrientNumber_VitaminD_D2_Plus_D3, name: "Vitamin D", percentOfGoal: 0.12),
            ]),
            onContinue: {}
        )
    }
}
