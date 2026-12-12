//
//  BodyMetricChart.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 12/12/26.
//

import Charts
import SwiftUI

/// One Body tab chart (weight, body fat or waist). It holds every reading; the range menu sets
/// the window on screen, a drag pans along the readings, a pinch zooms between a week and
/// everything, and a press and hold reads off a reading's date and value.
struct BodyMetricChart: View {

    struct Reading: Identifiable, Equatable {
        let date: SimpleDate
        /// In the unit shown.
        let value: Double
        var id: SimpleDate { date }
        var day: Date { date.toDate() ?? .now }
    }

    /// The dashed path from the newest reading to the goal at the deadline.
    struct Trajectory: Equatable {
        let from: Reading
        let deadline: Date
        let goal: Double
    }

    let name: String
    let color: Color
    /// Any order.
    let readings: [Reading]
    /// "lbs", "%", "in"; "%" goes without a space.
    let unit: String
    /// The goal line, or nil when there's no goal or it's hidden.
    let goal: Double?
    let trajectory: Trajectory?
    let goalStart: SimpleDate?
    /// What the range menu shows; the chart snaps back to it when the range changes.
    let window: BodyChartWindow
    /// Everything the chart can pan over.
    let domain: BodyChartWindow
    let padding: BodyChartWindow.ValuePadding
    /// The value axis with nothing to show.
    let emptyValues: ClosedRange<Double>

    @State private var scrollStart: Date
    @State private var visibleLength: TimeInterval
    @State private var pinchStart: BodyChartWindow?
    @State private var selectedDate: Date?

    init(
        name: String,
        color: Color,
        readings: [Reading],
        unit: String,
        goal: Double?,
        trajectory: Trajectory?,
        goalStart: SimpleDate?,
        window: BodyChartWindow,
        domain: BodyChartWindow,
        padding: BodyChartWindow.ValuePadding,
        emptyValues: ClosedRange<Double>
    ) {
        self.name = name
        self.color = color
        self.readings = readings.sorted { $0.date < $1.date }
        self.unit = unit
        self.goal = goal
        self.trajectory = trajectory
        self.goalStart = goalStart
        self.window = window
        self.domain = domain
        self.padding = padding
        self.emptyValues = emptyValues
        _scrollStart = State(initialValue: window.start)
        _visibleLength = State(initialValue: window.length)
    }

    private var visible: BodyChartWindow {
        BodyChartWindow(start: scrollStart, end: scrollStart.addingTimeInterval(visibleLength))
    }

    private var visibleReadings: [Reading] {
        readings.filter { visible.contains($0.date) }
    }

    private var valueDomain: ClosedRange<Double> {
        let values = visibleReadings.map(\.value) + (trajectory.map { [$0.from.value] } ?? [])
        return BodyChartWindow.valueDomain(values: values.isEmpty ? readings.map(\.value) : values, goal: goal, padding: padding, empty: emptyValues)
    }

    /// The reading nearest a press and hold.
    private var selectedReading: Reading? {
        guard let selectedDate else { return nil }
        return readings.min { abs($0.day.timeIntervalSince(selectedDate)) < abs($1.day.timeIntervalSince(selectedDate)) }
    }

    var body: some View {
        ZStack {
            chart
            if readings.isEmpty {
                Text("No \(name.lowercased()) data yet")
                    .foregroundStyle(.secondary)
            } else if visibleReadings.isEmpty {
                Text("No \(name.lowercased()) data for this period")
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: window) { _, window in
            withAnimation {
                scrollStart = window.start
                visibleLength = window.length
            }
        }
    }

    private var chart: some View {
        let valueDomain = valueDomain
        return Chart {
            ForEach(readings) { reading in
                AreaMark(
                    x: .value("Date", reading.day, unit: .day),
                    yStart: .value("Baseline", valueDomain.lowerBound),
                    yEnd: .value(name, reading.value)
                )
                .foregroundStyle(color.opacity(0.1).gradient)
                .interpolationMethod(.catmullRom)

                LineMark(
                    x: .value("Date", reading.day, unit: .day),
                    y: .value(name, reading.value)
                )
                .foregroundStyle(color)
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2))

                PointMark(
                    x: .value("Date", reading.day, unit: .day),
                    y: .value(name, reading.value)
                )
                .foregroundStyle(color)
                .symbolSize(reading == selectedReading ? 90 : 30)
            }

            if let trajectory {
                LineMark(
                    x: .value("Date", trajectory.from.day, unit: .day),
                    y: .value(name, trajectory.from.value),
                    series: .value("Series", "trajectory")
                )
                .foregroundStyle(Color.text.opacity(0.3))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))

                LineMark(
                    x: .value("Date", trajectory.deadline, unit: .day),
                    y: .value(name, trajectory.goal),
                    series: .value("Series", "trajectory")
                )
                .foregroundStyle(Color.text.opacity(0.3))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }

            if let goal {
                // Its label is an overlay: the line spans every reading, so the line's own
                // leading edge is usually scrolled out of view.
                RuleMark(y: .value("Goal", goal))
                    .foregroundStyle(Color.text.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 3]))
            }

            if let goalStart, let start = goalStart.toDate() {
                RuleMark(x: .value("Goal start", start, unit: .day))
                    .foregroundStyle(Color.text.opacity(0.35))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .annotation(position: .trailing, alignment: .top, spacing: 3) {
                        Text("Start")
                            .font(.caption2)
                            .foregroundStyle(Color.text.opacity(0.5))
                    }
            }

            if let selectedReading {
                RuleMark(x: .value("Selected", selectedReading.day, unit: .day))
                    .foregroundStyle(color.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        VStack(spacing: 2) {
                            Text(selectedReading.day.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(format(selectedReading.value))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(color)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    }
            }
        }
        .chartYScale(domain: valueDomain)
        .chartXScale(domain: domain.start...domain.end)
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: visibleLength)
        .chartScrollPosition(x: $scrollStart)
        // On a scrollable chart a press and hold selects, so a plain drag still pans.
        .chartXSelection(value: $selectedDate)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                AxisValueLabel(format: visibleLength > 300 * BodyChartWindow.day
                    ? .dateTime.month(.abbreviated).year(.twoDigits)
                    : .dateTime.month(.abbreviated).day())
                AxisGridLine()
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisValueLabel()
                AxisGridLine()
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let goal, let plotFrame = proxy.plotFrame, let y = proxy.position(forY: goal) {
                    let plot = geometry[plotFrame]
                    Text("Goal: \(format(goal))")
                        .font(.caption2)
                        .foregroundStyle(Color.text.opacity(0.5))
                        .fixedSize()
                        .offset(x: plot.minX + 4, y: plot.minY + y - 16)
                        .allowsHitTesting(false)
                }
            }
        }
        .simultaneousGesture(
            MagnifyGesture()
                .onChanged { value in
                    let start = pinchStart ?? visible
                    pinchStart = start
                    let zoomed = start.zoomed(by: value.magnification, within: domain)
                    scrollStart = zoomed.start
                    visibleLength = zoomed.length
                }
                .onEnded { _ in
                    pinchStart = nil
                }
        )
        .frame(height: 200)
        .opacity(readings.isEmpty ? 0.3 : 1)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(name) chart")
    }

    private func format(_ value: Double) -> String {
        unit == "%" ? "\(value.formatted(maxDigits: 1))%" : "\(value.formatted(maxDigits: 1)) \(unit)"
    }
}
