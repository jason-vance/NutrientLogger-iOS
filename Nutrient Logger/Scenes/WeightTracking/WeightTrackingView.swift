//
//  WeightTrackingView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 6/24/26.
//

import SwiftUI
import SwiftData
import Charts

struct WeightTrackingView: View {

    private static let streakMilestones: Set<Int> = [4, 8, 13, 26, 52]

    @Environment(\.modelContext) private var modelContext

    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Inject private var engagementAnalytics: EngagementAnalytics
    @Inject private var userService: UserService

    @AppStorage("preferredWeightUnit") private var preferredUnitRaw: String = BodyWeightUnit.lbs.rawValue
    @AppStorage("preferredHeightUnit") private var preferredHeightUnitRaw: String = HeightUnit.ftIn.rawValue
    @AppStorage("weightGoalKg") private var weightGoalKg: Double = 0
    @AppStorage("bodyFatGoalPercentage") private var bodyFatGoalPercentage: Double = 0
    @AppStorage("waistGoalCm") private var waistGoalCm: Double = 0
    @AppStorage(HealthKitManager.healthSyncEnabledKey) private var healthSyncEnabled = false

    @Query(sort: \WeightEntry.date, order: .reverse) private var allWeightEntries: [WeightEntry]
    @Query(sort: \BodyFatEntry.date, order: .reverse) private var allBodyFatEntries: [BodyFatEntry]
    @Query(sort: \WaistEntry.date, order: .reverse) private var allWaistEntries: [WaistEntry]

    @AppStorage("bodyMeasurementStreakCount") private var streakCount: Int = 0
    @AppStorage("bodyMeasurementStreakWeekStartDate") private var streakWeekStartDateRaw: Int = 0

    @AppStorage("bodyMetricOrder") private var bodyMetricOrderRaw: String = BodyMetric.defaultOrder
    @AppStorage("bodyMetric_weight_enabled") private var weightEnabled: Bool = true
    @AppStorage("bodyMetric_bodyFat_enabled") private var bodyFatEnabled: Bool = true
    @AppStorage("bodyMetric_bmi_enabled") private var bmiEnabled: Bool = true
    @AppStorage("bodyMetric_waist_enabled") private var waistEnabled: Bool = true
    @AppStorage("bodyGoalDeadlineRaw") private var bodyGoalDeadlineRaw: Double = 0

    @AppStorage(BodyChartRange.appStorageKey) private var periodRaw: String = BodyChartRange.oneMonth.rawValue
    @AppStorage(BodyChartRange.customStartKey) private var customStartRaw: Int = 0
    @AppStorage(BodyChartRange.customEndKey) private var customEndRaw: Int = 0
    @AppStorage(BodyGoalProgress.goalStartKey) private var goalStartRaw: Int = 0
    @AppStorage("bodyChart_weight_showGoal") private var showWeightGoal: Bool = true
    @AppStorage("bodyChart_bodyFat_showGoal") private var showBodyFatGoal: Bool = true
    @AppStorage("bodyChart_waist_showGoal") private var showWaistGoal: Bool = true
    @State private var showCustomRangeSheet: Bool = false
    @State private var showEntrySheet: Bool = false
    @State private var showStreakStats: Bool = false
    @State private var showCustomizeSheet: Bool = false
    @State private var hasImportedHealthKit: Bool = false

    private var streakStartDate: SimpleDate? {
        guard streakCount > 0,
              let weekStart = SimpleDate(rawValue: UInt32(streakWeekStartDateRaw))
        else { return nil }
        return weekStart.adding(days: -((streakCount - 1) * 7))
    }

    private var goalStart: SimpleDate? {
        goalStartRaw > 0 ? SimpleDate(rawValue: UInt32(goalStartRaw)) : nil
    }

    private var customStart: SimpleDate? {
        customStartRaw > 0 ? SimpleDate(rawValue: UInt32(customStartRaw)) : nil
    }

    private var customEnd: SimpleDate? {
        customEndRaw > 0 ? SimpleDate(rawValue: UInt32(customEndRaw)) : nil
    }

    /// The range menu's choice. Since Goal Start without a start date reads as a month.
    private var range: BodyChartRange {
        let range = BodyChartRange(storedValue: periodRaw)
        return range == .sinceGoalStart && goalStart == nil ? .oneMonth : range
    }

    private var preferredUnit: BodyWeightUnit {
        BodyWeightUnit(rawValue: preferredUnitRaw) ?? .lbs
    }

    private var preferredWaistUnit: WaistUnit {
        (HeightUnit(rawValue: preferredHeightUnitRaw) ?? .ftIn).waistUnit
    }

    private var hasWeightGoal: Bool { weightGoalKg > 0 }
    private var hasBodyFatGoal: Bool { bodyFatGoalPercentage > 0 }
    private var hasWaistGoal: Bool { waistGoalCm > 0 }

    private var goalDeadline: Date? {
        guard bodyGoalDeadlineRaw > 0 else { return nil }
        return Date(timeIntervalSinceReferenceDate: bodyGoalDeadlineRaw)
    }

    private var hasGoalDeadline: Bool { goalDeadline != nil }

    private var weeksToDeadline: Double? {
        guard let deadline = goalDeadline else { return nil }
        return max(deadline.timeIntervalSince(.now) / (7 * 86400), 0)
    }

    private var requiredWeeklyWeightChangeKg: Double? {
        guard let weeks = weeksToDeadline, weeks > 0,
              let currentKg = latestWeight?.weightKg,
              hasWeightGoal else { return nil }
        return (weightGoalKg - currentKg) / weeks
    }

    private var requiredWeeklyBodyFatChange: Double? {
        guard let weeks = weeksToDeadline, weeks > 0,
              let currentBF = latestBodyFat?.percentage,
              hasBodyFatGoal else { return nil }
        return (bodyFatGoalPercentage - currentBF) / weeks
    }

    private var requiredWeeklyWaistChangeCm: Double? {
        guard let weeks = weeksToDeadline, weeks > 0,
              let currentWaist = latestWaist?.circumferenceCm,
              hasWaistGoal else { return nil }
        return (waistGoalCm - currentWaist) / weeks
    }

    private var visibleMetrics: [BodyMetric] {
        BodyMetric.ordered(from: bodyMetricOrderRaw).filter { metric in
            switch metric {
            case .weight: return weightEnabled
            case .bodyFat: return bodyFatEnabled
            case .bmi: return bmiEnabled
            case .waist: return waistEnabled
            }
        }
    }

    private var earliestReading: SimpleDate? {
        [allWeightEntries.last?.date, allBodyFatEntries.last?.date, allWaistEntries.last?.date].compactMap { $0 }.min()
    }

    private var goalDeadlineDay: SimpleDate? {
        goalDeadline.flatMap { SimpleDate(date: $0) }
    }

    /// The range's window, stretched to the deadline when `deadline` is given.
    private func rangeWindow(deadline: SimpleDate? = nil) -> BodyChartWindow {
        BodyChartWindow.forRange(
            range,
            today: .today,
            earliest: earliestReading,
            customStart: customStart,
            customEnd: customEnd,
            goalStart: goalStart,
            deadline: deadline
        )
    }

    /// The readings in the range, for the cards' trends.
    private var filteredWeightEntries: [WeightEntry] {
        let window = rangeWindow()
        return allWeightEntries.filter { window.contains($0.date) }
    }

    private var filteredBodyFatEntries: [BodyFatEntry] {
        let window = rangeWindow()
        return allBodyFatEntries.filter { window.contains($0.date) }
    }

    private var filteredWaistEntries: [WaistEntry] {
        let window = rangeWindow()
        return allWaistEntries.filter { window.contains($0.date) }
    }

    private var latestWeight: WeightEntry? { allWeightEntries.first }
    private var latestBodyFat: BodyFatEntry? { allBodyFatEntries.first }
    private var latestWaist: WaistEntry? { allWaistEntries.first }

    private var weightTrend: Double? {
        guard let newest = filteredWeightEntries.first,
              let oldest = filteredWeightEntries.last,
              oldest.date < newest.date else { return nil }
        return newest.weightKg - oldest.weightKg
    }

    private var bodyFatTrend: Double? {
        guard let newest = filteredBodyFatEntries.first,
              let oldest = filteredBodyFatEntries.last,
              oldest.date < newest.date else { return nil }
        return newest.percentage - oldest.percentage
    }

    private var waistTrend: Double? {
        guard let newest = filteredWaistEntries.first,
              let oldest = filteredWaistEntries.last,
              oldest.date < newest.date else { return nil }
        return newest.circumferenceCm - oldest.circumferenceCm
    }

    private var bmi: Double? {
        guard let heightCm = userService.currentUser.heightCm, heightCm > 0,
              let weightKg = latestWeight?.weightKg else { return nil }
        let heightM = heightCm / 100.0
        return weightKg / (heightM * heightM)
    }

    private var loggedInPastWeek: Bool {
        let sevenDaysAgo = SimpleDate.today.adding(days: -6)
        let hasWeight = allWeightEntries.contains { $0.date >= sevenDaysAgo }
        let hasBodyFat = allBodyFatEntries.contains { $0.date >= sevenDaysAgo }
        let hasWaist = allWaistEntries.contains { $0.date >= sevenDaysAgo }
        return hasWeight || hasBodyFat || hasWaist
    }

    private func updateBodyMeasurementStreak() {
        let store = BodyMeasurementStreakStore()
        let streak = store.load().updated(loggedInPastWeek: loggedInPastWeek)

        streakCount = streak.count
        streakWeekStartDateRaw = streak.weekStartDate.map { Int($0) } ?? 0

        store.save(streak)
    }

    private func importHealthKitData() {
        guard healthSyncEnabled, !hasImportedHealthKit else { return }
        hasImportedHealthKit = true

        Task {
            let _ = await HealthKitManager.shared.requestAuthorization()
            let weightHistory = await HealthKitManager.shared.fetchWeightHistory()
            let bodyFatHistory = await HealthKitManager.shared.fetchBodyFatHistory()
            let waistHistory = await HealthKitManager.shared.fetchWaistHistory()

            await MainActor.run {
                for entry in weightHistory {
                    guard let simpleDate = SimpleDate(date: entry.date) else { continue }
                    let descriptor = FetchDescriptor<WeightEntry>(
                        predicate: #Predicate { $0.date == simpleDate }
                    )
                    if (try? modelContext.fetch(descriptor).first) == nil {
                        modelContext.insert(WeightEntry(date: simpleDate, weightKg: entry.kg))
                    }
                }

                for entry in bodyFatHistory {
                    guard let simpleDate = SimpleDate(date: entry.date) else { continue }
                    let descriptor = FetchDescriptor<BodyFatEntry>(
                        predicate: #Predicate { $0.date == simpleDate }
                    )
                    if (try? modelContext.fetch(descriptor).first) == nil {
                        modelContext.insert(BodyFatEntry(date: simpleDate, percentage: entry.percentage))
                    }
                }

                for entry in waistHistory {
                    guard let simpleDate = SimpleDate(date: entry.date) else { continue }
                    let descriptor = FetchDescriptor<WaistEntry>(
                        predicate: #Predicate { $0.date == simpleDate }
                    )
                    if (try? modelContext.fetch(descriptor).first) == nil {
                        modelContext.insert(WaistEntry(date: simpleDate, circumferenceCm: entry.cm))
                    }
                }

                try? modelContext.save()
            }
        }
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 2 * .spacingDefault) {
                PremiumCTARow(trigger: .weightGoal, size: .small)
                StreakCardView(count: streakCount, unit: "Week", milestones: Self.streakMilestones, onTap: { showStreakStats = true })
                CurrentValues()
                let chartMetrics = visibleMetrics.filter(\.hasChart)
                if !chartMetrics.isEmpty {
                    RangeMenu()
                    ForEach(chartMetrics) { metric in
                        ChartCard(for: metric)
                    }
                }
                HistoryLink()
            }
            .padding(.horizontal)
        }
        .readableContentWidth()
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle("Body")
        .toolbar { Toolbar() }
        .onAppear { importHealthKitData() }
        .onChange(of: allWeightEntries.count, initial: true) { updateBodyMeasurementStreak() }
        .onChange(of: allBodyFatEntries.count, initial: true) { updateBodyMeasurementStreak() }
        .onChange(of: allWaistEntries.count, initial: true) { updateBodyMeasurementStreak() }
        .sheet(isPresented: $showEntrySheet) {
            WeightEntrySheet()
        }
        .sheet(isPresented: $showCustomizeSheet) {
            BodySettingsSheet()
        }
        .sheet(isPresented: $showCustomRangeSheet) {
            BodyChartCustomRangeSheet(startRaw: $customStartRaw, endRaw: $customEndRaw)
        }
        .sheet(isPresented: $showStreakStats) {
            StreakStatsView(
                title: "Body Measurement",
                count: streakCount,
                unit: "Week",
                longestCount: nil,
                startDate: streakStartDate,
                milestones: Self.streakMilestones
            )
        }
    }

    @ToolbarContentBuilder private func Toolbar() -> some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showCustomizeSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showEntrySheet = true
            } label: {
                Image(systemName: "plus")
            }
        }
    }

    // MARK: - Current Values

    @ViewBuilder private func CurrentValues() -> some View {
        if !visibleMetrics.isEmpty {
            if visibleMetrics.count == 1 {
                MetricCard(for: visibleMetrics[0])
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: .spacingDefault) {
                    ForEach(visibleMetrics) { metric in
                        MetricCard(for: metric)
                    }
                }
            }
        }
    }

    @ViewBuilder private func MetricCard(for metric: BodyMetric) -> some View {
        switch metric {
        case .weight: CurrentWeightCard()
        case .bodyFat: CurrentBodyFatCard()
        case .bmi: CurrentBMICard()
        case .waist: CurrentWaistCard()
        }
    }

    @ViewBuilder private func CurrentWeightCard() -> some View {
        VStack(spacing: 4) {
            HStack {
                Spacer()
                Text("Weight")
                    .font(.subheadline)
                    .fontWeight(.light)
                Spacer()
            }
            if let latest = latestWeight {
                HStack(spacing: 4) {
                    Image(systemName: "scalemass.fill")
                        .foregroundStyle(Color.blue)
                    Text("\(preferredUnit.fromKg(latest.weightKg).formatted(maxDigits: 1))\(preferredUnit.label)")
                        .contentTransition(.numericText())
                }
                .font(.title2)
                .fontWeight(.semibold)
                .fontDesign(.rounded)
                if let trend = weightTrend {
                    TrendIndicator(trend: preferredUnit.fromKg(trend))
                }
            } else {
                Text("--")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(Color.text)
        .padding(.vertical)
        .inCard(backgroundColor: Color.gray)
    }

    @ViewBuilder private func CurrentBodyFatCard() -> some View {
        VStack(spacing: 4) {
            HStack {
                Spacer()
                Text("Body Fat")
                    .font(.subheadline)
                    .fontWeight(.light)
                Spacer()
            }
            if let latest = latestBodyFat {
                HStack(spacing: 4) {
                    Image(systemName: "percent")
                        .foregroundStyle(Color.orange)
                    Text("\(latest.percentage.formatted(maxDigits: 1))%")
                        .contentTransition(.numericText())
                }
                .font(.title2)
                .fontWeight(.semibold)
                .fontDesign(.rounded)
                if let trend = bodyFatTrend {
                    TrendIndicator(trend: trend)
                }
            } else {
                Text("--")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(Color.text)
        .padding(.vertical)
        .inCard(backgroundColor: Color.gray)
    }

    @ViewBuilder private func CurrentBMICard() -> some View {
        VStack(spacing: 4) {
            HStack {
                Spacer()
                Text("BMI")
                    .font(.subheadline)
                    .fontWeight(.light)
                Spacer()
            }
            if let bmi {
                HStack(spacing: 4) {
                    Image(systemName: "figure.arms.open")
                        .foregroundStyle(Color.purple)
                    Text(bmi.formatted(maxDigits: 1))
                        .contentTransition(.numericText())
                }
                .font(.title2)
                .fontWeight(.semibold)
                .fontDesign(.rounded)
            } else {
                Text("--")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Text(userService.currentUser.heightCm == nil ? "Set height in profile" : "Log weight to calculate")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .foregroundStyle(Color.text)
        .padding(.vertical)
        .inCard(backgroundColor: Color.gray)
    }

    @ViewBuilder private func CurrentWaistCard() -> some View {
        VStack(spacing: 4) {
            HStack {
                Spacer()
                Text("Waist")
                    .font(.subheadline)
                    .fontWeight(.light)
                Spacer()
            }
            if let latest = latestWaist {
                HStack(spacing: 4) {
                    Image(systemName: "ruler")
                        .foregroundStyle(Color.green)
                    Text("\(preferredWaistUnit.fromCm(latest.circumferenceCm).formatted(maxDigits: 1))\(preferredWaistUnit.label)")
                        .contentTransition(.numericText())
                }
                .font(.title2)
                .fontWeight(.semibold)
                .fontDesign(.rounded)
                if let trend = waistTrend {
                    TrendIndicator(trend: preferredWaistUnit.fromCm(trend))
                }
            } else {
                Text("--")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(Color.text)
        .padding(.vertical)
        .inCard(backgroundColor: Color.gray)
    }

    @ViewBuilder private func TrendIndicator(trend: Double) -> some View {
        let isUp = trend > 0.05
        let isDown = trend < -0.05
        HStack(spacing: 2) {
            Image(systemName: isUp ? "arrow.up.right" : isDown ? "arrow.down.right" : "arrow.right")
                .font(.caption.bold())
            Text("\(abs(trend).formatted(maxDigits: 1))")
                .font(.caption)
        }
        .foregroundStyle(isUp ? .red : isDown ? .green : .secondary)
    }

    // MARK: - Range Menu

    @ViewBuilder private func RangeMenu() -> some View {
        HStack {
            Spacer()
            Menu {
                Picker("Range", selection: Binding(
                    get: { range },
                    set: { newRange in
                        periodRaw = newRange.rawValue
                        if newRange == .custom { showCustomRangeSheet = true }
                    }
                )) {
                    ForEach(BodyChartRange.fixed) { range in
                        Text(range.title).tag(range)
                    }
                    if goalStart != nil {
                        Text(BodyChartRange.sinceGoalStart.title).tag(BodyChartRange.sinceGoalStart)
                    }
                    Text(BodyChartRange.custom.title).tag(BodyChartRange.custom)
                }
                if range == .custom {
                    Button("Edit Custom Range…", systemImage: "calendar") {
                        showCustomRangeSheet = true
                    }
                }
            } label: {
                Label(rangeLabel, systemImage: "calendar")
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Chart range: \(rangeLabel)")
        }
    }

    /// "3 Months", "Since Nov 1", "Jan 1 – Mar 31".
    private var rangeLabel: String {
        switch range {
        case .sinceGoalStart:
            guard let start = goalStart?.toDate() else { return range.title }
            return "Since \(start.formatted(.dateTime.month(.abbreviated).day()))"
        case .custom:
            guard let start = customStart?.toDate(), let end = customEnd?.toDate() else { return range.title }
            let format = Date.FormatStyle.dateTime.month(.abbreviated).day()
            return "\(start.formatted(format)) – \(end.formatted(format))"
        default:
            return range.title
        }
    }

    // MARK: - Charts

    private struct ChartConfig {
        let name: String
        let color: Color
        let readings: [BodyMetricChart.Reading]
        let unit: String
        /// Nil without a goal.
        let goal: Double?
        let showGoal: Binding<Bool>
        /// "lose 1.2 lbs/wk to reach goal by Mar 1"
        let rateText: String?
        let padding: BodyChartWindow.ValuePadding
        let emptyValues: ClosedRange<Double>
    }

    private func chartConfig(for metric: BodyMetric) -> ChartConfig? {
        let deadlineLabel = goalDeadline?.formatted(date: .abbreviated, time: .omitted)
        switch metric {
        case .weight:
            return ChartConfig(
                name: "Weight",
                color: .blue,
                readings: allWeightEntries.map { .init(date: $0.date, value: preferredUnit.fromKg($0.weightKg)) },
                unit: preferredUnit.label,
                goal: hasWeightGoal ? preferredUnit.fromKg(weightGoalKg) : nil,
                showGoal: $showWeightGoal,
                rateText: requiredWeeklyWeightChangeKg.flatMap { rate in
                    deadlineLabel.map { "\(rate < 0 ? "lose" : "gain") \(preferredUnit.fromKg(abs(rate)).formatted(maxDigits: 2)) \(preferredUnit.label)/wk to reach goal by \($0)" }
                },
                padding: .proportional(0.02),
                emptyValues: preferredUnit == .lbs ? 100...250 : 45...115
            )
        case .bodyFat:
            return ChartConfig(
                name: "Body Fat",
                color: .orange,
                readings: allBodyFatEntries.map { .init(date: $0.date, value: $0.percentage) },
                unit: "%",
                goal: hasBodyFatGoal ? bodyFatGoalPercentage : nil,
                showGoal: $showBodyFatGoal,
                rateText: requiredWeeklyBodyFatChange.flatMap { rate in
                    deadlineLabel.map { "\(rate < 0 ? "lose" : "gain") \(abs(rate).formatted(maxDigits: 2))%/wk to reach goal by \($0)" }
                },
                padding: .points(2),
                emptyValues: 10...40
            )
        case .waist:
            return ChartConfig(
                name: "Waist",
                color: .green,
                readings: allWaistEntries.map { .init(date: $0.date, value: preferredWaistUnit.fromCm($0.circumferenceCm)) },
                unit: preferredWaistUnit.label,
                goal: hasWaistGoal ? preferredWaistUnit.fromCm(waistGoalCm) : nil,
                showGoal: $showWaistGoal,
                rateText: requiredWeeklyWaistChangeCm.flatMap { rate in
                    deadlineLabel.map { "\(rate < 0 ? "lose" : "gain") \(preferredWaistUnit.fromCm(abs(rate)).formatted(maxDigits: 2)) \(preferredWaistUnit.label)/wk to reach goal by \($0)" }
                },
                padding: .proportional(0.03),
                emptyValues: preferredWaistUnit == .inches ? 25...50 : 60...130
            )
        case .bmi:
            return nil
        }
    }

    @ViewBuilder private func ChartCard(for metric: BodyMetric) -> some View {
        if let config = chartConfig(for: metric) {
            let shownGoal = config.showGoal.wrappedValue ? config.goal : nil
            let latest = config.readings.max { $0.date < $1.date }
            let trajectory: BodyMetricChart.Trajectory? = {
                guard let shownGoal, let latest, let deadline = goalDeadline else { return nil }
                return .init(from: latest, deadline: deadline, goal: shownGoal)
            }()
            let window = rangeWindow(deadline: trajectory == nil ? nil : goalDeadlineDay)
            VStack(spacing: .spacingDefault) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(config.name)
                            .listSectionHeader()
                        if let progress = goalProgressText(config) {
                            Text(progress)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let rateText = config.rateText {
                            Text(rateText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if config.goal != nil {
                        Menu {
                            Toggle("Show Goal", isOn: config.showGoal)
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityLabel("\(config.name) chart options")
                    }
                }
                BodyMetricChart(
                    name: config.name,
                    color: config.color,
                    readings: config.readings,
                    unit: config.unit,
                    goal: shownGoal,
                    trajectory: trajectory,
                    goalStart: config.goal == nil ? nil : goalStart,
                    window: window,
                    domain: window.domain(readings: config.readings.map(\.date)),
                    padding: config.padding,
                    emptyValues: config.emptyValues
                )
                .padding()
                .inCard(backgroundColor: Color.gray)
            }
        }
    }

    /// "Down 4.2 of 10 lbs since Nov 1 (42%)", with a goal and its start date.
    private func goalProgressText(_ config: ChartConfig) -> String? {
        guard let goal = config.goal, let goalStart, let startDay = goalStart.toDate() else { return nil }
        let progress = BodyGoalProgress(readings: config.readings.map { ($0.date, $0.value) }, startDate: goalStart, goal: goal)
        return progress?.summary(unit: config.unit, since: startDay.formatted(.dateTime.month(.abbreviated).day()))
    }

    // MARK: - History

    @ViewBuilder private func HistoryLink() -> some View {
        NavigationLink {
            WeightHistoryView()
        } label: {
            HStack {
                Text("View History")
                    .font(.subheadline)
                    .fontWeight(.light)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Color.text)
            .padding()
            .inCard(backgroundColor: Color.gray)
        }
    }
}

#Preview {
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }
    let _ = swinjectContainer.autoregister(PremiumAnalytics.self) { MockPremiumAnalytics() }

    NavigationStack {
        WeightTrackingView()
    }
    .environmentObject(SubscriptionManager(isForScreenshots: true))
}
