//
//  DashboardWeeklyNutrientWatchSection.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 6/29/26.
//

import SwiftUI

/// The lookback window the weekly watch card uses to compute lows/highs/balances. User-configurable
/// in Nutrition Settings; defaults to 7 days. Shared by the card and the settings screen.
enum WeeklyWatchWindow {
    static let appStorageKey = "weeklyWatch_windowDays"
    static let defaultDays = 7
    static let options = [1, 3, 7, 14, 30]

    /// Card header, e.g. "Today" for 1 day, "This Week" for 7, otherwise "Last N Days".
    static func title(forDays days: Int) -> String {
        switch days {
        case 1: return "Today"
        case 7: return "This Week"
        default: return "Last \(days) Days"
        }
    }

    /// Trailing phrase for the locked-card summary, e.g. "today" / "this week" / "in the last 14 days".
    static func summarySuffix(forDays days: Int) -> String {
        switch days {
        case 1: return "today"
        case 7: return "this week"
        default: return "in the last \(days) days"
        }
    }

    /// Menu label for the picker, e.g. "1 day" / "7 days".
    static func optionLabel(forDays days: Int) -> String {
        days == 1 ? "1 day" : "\(days) days"
    }
}

/// Combines the "running low" (deficiency), "over the upper limit" (high), and "out of balance"
/// (ratio) signals into a single card, since all three are the same "things to watch" concept and
/// share the same lookback window (configurable; 7 days by default).
struct DashboardWeeklyNutrientWatchSection: View {

    @AppStorage(WeeklyWatchWindow.appStorageKey) private var windowDays: Int = WeeklyWatchWindow.defaultDays

    @Inject private var rdiLibrary: NutrientRdiLibrary
    @Inject private var userService: UserService
    @Inject private var remoteDatabase: RemoteDatabase
    @Inject private var premiumAnalytics: PremiumAnalytics

    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @State private var showMarketingView: Bool = false
    @State private var deficiencies: [DeficientNutrient] = []
    @State private var highNutrients: [HighNutrient] = []
    @State private var balances: [NutrientBalanceResult] = []
    @State private var balanceContributions: [String: BalanceContributions] = [:]
    @State private var selectedBalance: NutrientBalanceResult?
    /// Nutrients that stopped running low because of what was just logged. Each shows as a green
    /// chip for a moment before leaving the card (see `celebrateClosedGaps`).
    @State private var closedGaps: [DeficientNutrient] = []
    /// Gaps closed while the card was off screen (usually while logging from search). They stay on
    /// the card as low until the user comes back, then close where they can see it.
    @State private var gapsClosedOffScreen: [DeficientNutrient] = []
    @State private var isVisible = false
    @State private var celebrations = 0
    /// Whether the card's figures have been worked out at least once (see `body`).
    @State private var hasLoaded = false
    /// Counts checks started, so a slower earlier check can't land over a newer one.
    @State private var checkGeneration = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isUnlocked: Bool { subscriptionManager.isSubscribed || forceUnlocked }

    /// How long a closed gap stays on the card.
    private static let closedGapDuration: Duration = .seconds(1.8)

    @AppStorage(NutrientBalanceSettings.hiddenKey) private var balanceHiddenRaw: String = ""
    @AppStorage(NutrientBalanceSettings.customKey) private var balanceCustomRaw: String = ""

    let allConsumedFoods: [ConsumedFood]
    let date: SimpleDate

    /// When set, lows/highs resolve against this user instead of the signed-in one. Used only by the
    /// onboarding demo dashboard so it can show a reference-adult watch card without a real profile.
    var userOverride: User?

    /// When true, the full (unlocked) card renders regardless of subscription status. Used only by
    /// the onboarding demo so the sample day shows the actual lows/highs instead of the locked teaser.
    var forceUnlocked: Bool = false

    /// When set, the card covers all the food it's given, whatever the window setting, under this
    /// title. Used by the January challenge's look at its seven days, which needn't be the last
    /// seven.
    var fixedPeriodTitle: String?

    private var periodTitle: String {
        fixedPeriodTitle ?? WeeklyWatchWindow.title(forDays: windowDays)
    }

    /// How the period reads after "3 running low" or "Nothing logged".
    private var periodSuffix: String {
        fixedPeriodTitle == nil ? WeeklyWatchWindow.summarySuffix(forDays: windowDays) : "on these days"
    }

    /// Whether a nutrient's chip opens its trend chart. Not under a fixed period: a trend covers
    /// the days up to today, not the card's days, and it's a Premium feature of its own that the
    /// January challenge's free look doesn't hand out.
    private var chipsOpenTrends: Bool { fixedPeriodTitle == nil }

    /// The line under the title saying what can be tapped, if anything can.
    private var tapHint: String? {
        if chipsOpenTrends { return "Tap a nutrient for its trend, or a balance for the foods behind it" }
        return balances.isEmpty ? nil : "Tap a balance for the foods behind it"
    }

    private var user: User { userOverride ?? userService.currentUser.withReferenceAgeIfMissing }

    private var effectiveRatios: [NutrientRatio] {
        NutrientBalanceSettings.effectiveRatios(hiddenRaw: balanceHiddenRaw, customRaw: balanceCustomRaw)
    }

    private nonisolated static let trackedNutrientIds: [String] =
        DashboardVitaminsSection.orderedWhitelist + DashboardMineralsSection.orderedWhitelist

    struct DeficientNutrient: Identifiable {
        let id: String
        let name: String
        let percentage: Double
        let nutrient: Nutrient
        /// Everyday foods that would help, fitting the user's diet. See `GapFoods`.
        var suggestions: [GapFoods.Suggestion] = []
    }

    struct HighNutrient: Identifiable {
        let id: String
        let name: String
        let percentageOfLimit: Double
        let nutrient: Nutrient
    }

    private var recentFoods: [ConsumedFood] {
        guard fixedPeriodTitle == nil else { return allConsumedFoods }
        let startDate = date.adding(days: -(windowDays - 1))
        return allConsumedFoods.filter { $0.dateLogged >= startDate && $0.dateLogged <= date }
    }

    /// `celebrateClosures` is true only when the foods changed on the same day, so switching days or
    /// settings never reads as having closed a gap.
    private func updateWeeklyNutrients(celebrateClosures: Bool = false) {
        let foods = recentFoods
        guard !foods.isEmpty else {
            closedGaps = []
            gapsClosedOffScreen = []
            deficiencies = []
            highNutrients = []
            balances = []
            balanceContributions = [:]
            hasLoaded = true
            return
        }

        let user = self.user
        let rdiLibrary = self.rdiLibrary
        let remoteDatabase = self.remoteDatabase
        let ratios = self.effectiveRatios

        checkGeneration += 1
        let generation = checkGeneration

        Task {
            let results = await Self.weeklyWatch(
                foods: foods,
                ratios: ratios,
                user: user,
                rdiLibrary: rdiLibrary,
                remoteDatabase: remoteDatabase
            )
            // The foods or settings changed while this one ran; the newer check will land instead.
            guard generation == checkGeneration else { return }
            let previous = deficiencies
            let stillLow = Set(results.deficiencies.map(\.id))
            // Only the unlocked card names nutrients, so only it can show one closing.
            let closed = celebrateClosures && isUnlocked ? previous.filter { !stillLow.contains($0.id) } : []
            if isVisible || closed.isEmpty {
                withAnimation(closed.isEmpty || reduceMotion ? nil : .snappy) {
                    deficiencies = results.deficiencies
                    closedGaps.removeAll { stillLow.contains($0.id) }
                    closedGaps.append(contentsOf: closed)
                }
                gapsClosedOffScreen = []
                if !closed.isEmpty { celebrateClosedGaps(closed) }
            } else {
                deficiencies = results.deficiencies + closed
                gapsClosedOffScreen = closed
            }
            highNutrients = results.highNutrients
            balances = results.balances
            balanceContributions = results.balanceContributions
            hasLoaded = true
        }
    }

    /// Closes, on screen, the gaps that closed while the user was away from the card.
    private func closeGapsClosedOffScreen() {
        guard !gapsClosedOffScreen.isEmpty else { return }
        Task {
            // Let the navigation back finish so the change is seen.
            try? await Task.sleep(for: .seconds(0.35))
            let held = gapsClosedOffScreen.filter { held in deficiencies.contains { $0.id == held.id } }
            gapsClosedOffScreen = []
            guard !held.isEmpty else { return }
            let ids = Set(held.map(\.id))
            withAnimation(reduceMotion ? nil : .snappy) {
                deficiencies.removeAll { ids.contains($0.id) }
                closedGaps.append(contentsOf: held)
            }
            celebrateClosedGaps(held)
        }
    }

    private func celebrateClosedGaps(_ closed: [DeficientNutrient]) {
        let ids = Set(closed.map(\.id))
        celebrations += 1
        Task {
            try? await Task.sleep(for: Self.closedGapDuration)
            withAnimation(reduceMotion ? nil : .snappy) {
                closedGaps.removeAll { ids.contains($0.id) }
            }
        }
    }

    struct WeeklyWatchResults {
        var deficiencies: [DeficientNutrient] = []
        var highNutrients: [HighNutrient] = []
        var balances: [NutrientBalanceResult] = []
        /// Keyed by balance id; only the balances that actually came back out of range.
        var balanceContributions: [String: BalanceContributions] = [:]
    }

    /// What the check reads from each logged food. Copied off the SwiftData model, which belongs to
    /// the main actor while it's in the main context, so the check can run in a background task.
    struct WatchFood {
        let fdcId: Int
        let portion: Portion
        let dateLogged: SimpleDate

        init(fdcId: Int, portion: Portion, dateLogged: SimpleDate) {
            self.fdcId = fdcId
            self.portion = portion
            self.dateLogged = dateLogged
        }

        init(_ food: ConsumedFood) {
            self.init(fdcId: food.fdcId, portion: food.portion, dateLogged: food.dateLogged)
        }
    }

    /// Runs the check in a background task: the first one after launch reads dozens of foods from
    /// the database, which froze the Nutrition tab when it ran on the main thread. The foods are
    /// copied here first, on the main actor, where their models live.
    @MainActor static func weeklyWatch(
        foods: [ConsumedFood],
        ratios: [NutrientRatio],
        user: User,
        rdiLibrary: NutrientRdiLibrary,
        remoteDatabase: RemoteDatabase
    ) async -> WeeklyWatchResults {
        let entries = foods.map(WatchFood.init)
        return await Task.detached(priority: .userInitiated) {
            DashboardWeeklyNutrientWatchSection.computeWeeklyWatch(
                entries: entries,
                ratios: ratios,
                user: user,
                rdiLibrary: rdiLibrary,
                remoteDatabase: remoteDatabase
            )
        }.value
    }

    /// Synchronous, for callers already on the main actor that can't wait (the reminder tip).
    /// Prefer `weeklyWatch`, which doesn't block.
    static func computeWeeklyWatch(
        foods: [ConsumedFood],
        ratios: [NutrientRatio],
        user: User,
        rdiLibrary: NutrientRdiLibrary,
        remoteDatabase: RemoteDatabase
    ) -> WeeklyWatchResults {
        computeWeeklyWatch(
            entries: foods.map(WatchFood.init),
            ratios: ratios,
            user: user,
            rdiLibrary: rdiLibrary,
            remoteDatabase: remoteDatabase
        )
    }

    // Hits the on-disk food database, so run it off the main thread (see `weeklyWatch`). All
    // three signals share one aggregation pass over the week's foods so the database is only
    // read once. Also used by the first-day recap, the reminder tip and onboarding's usual day.
    // Nonisolated, like the helpers below: a view's static methods are otherwise main-actor only.
    nonisolated static func computeWeeklyWatch(
        entries foods: [WatchFood],
        ratios: [NutrientRatio],
        user: User,
        rdiLibrary: NutrientRdiLibrary,
        remoteDatabase: RemoteDatabase
    ) -> WeeklyWatchResults {
        let ratioIds = Set(ratios.flatMap { $0.allNutrientIds })
        let idsToAggregate = Set(trackedNutrientIds).union(ratioIds)
        let (daysWithData, totals, gramsByNutrientAndFood, measuredIds) = aggregateTotals(
            foods: foods,
            nutrientIds: idsToAggregate,
            contributionNutrientIds: ratioIds,
            remoteDatabase: remoteDatabase
        )
        guard daysWithData > 0 else { return WeeklyWatchResults() }

        let balances = computeBalances(totals: totals, ratios: ratios)
        let ratiosById = Dictionary(uniqueKeysWithValues: ratios.map { ($0.id, $0) })

        let deficiencies = computeDeficiencies(totals: totals, daysWithData: daysWithData, user: user, rdiLibrary: rdiLibrary)
            .filter { measuredIds.contains($0.id) }
            .map { deficiency in
                var deficiency = deficiency
                deficiency.suggestions = GapFoodSuggester.shared.suggestions(
                    for: deficiency.id,
                    user: user,
                    rdiLibrary: rdiLibrary,
                    remoteDatabase: remoteDatabase
                )
                return deficiency
            }

        return WeeklyWatchResults(
            deficiencies: deficiencies,
            highNutrients: computeHighs(totals: totals, daysWithData: daysWithData, user: user, rdiLibrary: rdiLibrary),
            balances: balances,
            balanceContributions: balances.reduce(into: [:]) { result, balance in
                guard let ratio = ratiosById[balance.id] else { return }
                result[balance.id] = NutrientBalanceContributors.contributions(
                    for: ratio,
                    gramsByNutrientAndFood: gramsByNutrientAndFood
                )
            }
        )
    }

    /// Sums each nutrient's daily intake across the days that have logged food, keeping one
    /// representative `Nutrient` (for its unit/name) per id. Grouping by date means empty days
    /// don't count against the average, matching how deficiencies are measured.
    ///
    /// For the nutrients named in `contributionNutrientIds` it also keeps a per-food breakdown
    /// (in grams, the unit balances are computed in) so the balance sheet can name the foods
    /// driving each side of a ratio.
    private nonisolated static func aggregateTotals(
        foods: [WatchFood],
        nutrientIds: Set<String>,
        contributionNutrientIds: Set<String>,
        remoteDatabase: RemoteDatabase
    ) -> (
        daysWithData: Int,
        totals: [String: (total: Double, nutrient: Nutrient)],
        gramsByNutrientAndFood: [String: [String: Double]],
        measuredIds: Set<String>
    ) {
        let foodsByDate = Dictionary(grouping: foods) { $0.dateLogged }
        var totals: [String: (total: Double, nutrient: Nutrient)] = [:]
        var gramsByNutrientAndFood: [String: [String: Double]] = [:]
        // Food weight eaten, and the part of it from foods that report each nutrient at all
        // (a reported 0 counts: lentils have no B12, which is different from not knowing).
        var totalFoodGrams = 0.0
        var reportedFoodGrams: [String: Double] = [:]

        for (_, dayFoods) in foodsByDate {
            let foodItems: [FoodItem] = dayFoods.compactMap { consumedFood in
                do {
                    var food = try remoteDatabase.getFood(String(consumedFood.fdcId))
                    food = try food?.applyingPortion(consumedFood.portion)
                    return food
                } catch {
                    return nil
                }
            }

            let dayAggregator = NutrientDataAggregator(foodItems)
            totalFoodGrams += foodItems.reduce(0) { $0 + $1.amount * $1.gramWeight }

            for nutrientId in nutrientIds {
                let pairs = dayAggregator.nutrientsByNutrientNumber[nutrientId] ?? []
                let amount = pairs.reduce(into: 0.0) { $0 += $1.nutrient.amount }
                reportedFoodGrams[nutrientId, default: 0] += foodItems
                    .filter { $0.reports(nutrientNumber: nutrientId) }
                    .reduce(0) { $0 + $1.amount * $1.gramWeight }

                if contributionNutrientIds.contains(nutrientId) {
                    for pair in pairs {
                        let grams = WeightUnit.unitFrom(pair.nutrient).convertTo(.gram, pair.nutrient.amount)
                        guard grams > 0 else { continue }
                        gramsByNutrientAndFood[nutrientId, default: [:]][pair.food.name, default: 0] += grams
                    }
                }

                if var existing = totals[nutrientId] {
                    existing.total += amount
                    totals[nutrientId] = existing
                } else {
                    let nutrient = pairs.first?.nutrient
                        ?? remoteDatabase.getNutrient(withId: nutrientId)
                        ?? Nutrient(fdcNumber: nutrientId, name: "Unknown", unitName: "")
                    totals[nutrientId] = (total: amount, nutrient: nutrient)
                }
            }
        }

        let measuredIds = Set(nutrientIds.filter {
            NutrientCoverage.isMeasured(reportedGrams: reportedFoodGrams[$0] ?? 0, totalGrams: totalFoodGrams)
        })
        return (foodsByDate.count, totals, gramsByNutrientAndFood, measuredIds)
    }

    private nonisolated static func computeDeficiencies(
        totals: [String: (total: Double, nutrient: Nutrient)],
        daysWithData: Int,
        user: User,
        rdiLibrary: NutrientRdiLibrary
    ) -> [DeficientNutrient] {
        trackedNutrientIds.compactMap { nutrientId in
            let rdi = NutrientGoalDefaults.effectiveRdi(
                for: nutrientId,
                user: user,
                rdiLibrary: rdiLibrary
            )
            guard let rdi, rdi.recommendedAmount > 0 else { return nil }

            guard let entry = totals[nutrientId] else { return nil }
            let averageAmount = entry.total / Double(daysWithData)

            let foodsUnit = WeightUnit.unitFrom(entry.nutrient)
            let convertedRdi = (foodsUnit == rdi.unit) ? rdi : rdi.convertedTo(foodsUnit)

            let percentage = averageAmount / convertedRdi.recommendedAmount
            guard percentage < 0.5 else { return nil }

            let displayName = FdcNutrientGroupMapper.nutrientDisplayNames[nutrientId] ?? entry.nutrient.name

            return DeficientNutrient(
                id: nutrientId,
                name: displayName,
                percentage: percentage,
                nutrient: entry.nutrient
            )
        }
        .sorted { $0.percentage < $1.percentage }
    }

    private nonisolated static func computeHighs(
        totals: [String: (total: Double, nutrient: Nutrient)],
        daysWithData: Int,
        user: User,
        rdiLibrary: NutrientRdiLibrary
    ) -> [HighNutrient] {
        trackedNutrientIds.compactMap { nutrientId -> HighNutrient? in
            guard let rdi = NutrientGoalDefaults.effectiveRdi(
                for: nutrientId,
                user: user,
                rdiLibrary: rdiLibrary
            ) else { return nil }

            guard let entry = totals[nutrientId] else { return nil }
            let averageAmount = entry.total / Double(daysWithData)

            let foodsUnit = WeightUnit.unitFrom(entry.nutrient)
            let convertedRdi = (foodsUnit == rdi.unit) ? rdi : rdi.convertedTo(foodsUnit)

            guard let result = HighLimitCalculator.evaluate(
                averageAmount: averageAmount,
                upperLimit: convertedRdi.upperLimit
            ) else {
                return nil
            }

            let displayName = FdcNutrientGroupMapper.nutrientDisplayNames[nutrientId] ?? entry.nutrient.name

            return HighNutrient(
                id: nutrientId,
                name: displayName,
                percentageOfLimit: result.percentageOfLimit,
                nutrient: entry.nutrient
            )
        }
        .sorted { $0.percentageOfLimit > $1.percentageOfLimit }
    }

    private nonisolated static func computeBalances(
        totals: [String: (total: Double, nutrient: Nutrient)],
        ratios: [NutrientRatio]
    ) -> [NutrientBalanceResult] {
        // Convert every side to a common unit (grams) so a ratio is unitless and sides made of
        // different nutrients still add up. Ratios cancel the day count, so raw totals are fine.
        var gramsByNutrient: [String: Double] = [:]
        for (id, entry) in totals {
            let unit = WeightUnit.unitFrom(entry.nutrient)
            gramsByNutrient[id] = unit.convertTo(.gram, entry.total)
        }

        return ratios
            .compactMap { NutrientBalanceCalculator.evaluate(ratio: $0, gramsByNutrient: gramsByNutrient) }
            .sorted { $0.severity > $1.severity }
    }

    private func colorPalette(for nutrientId: String) -> ColorPalette {
        let groupKey = DashboardVitaminsSection.orderedWhitelist.contains(nutrientId)
            ? FdcNutrientGroupMapper.GroupNumber_VitaminsAndOtherComponents
            : FdcNutrientGroupMapper.GroupNumber_Minerals
        return ColorPaletteService.getColorPaletteFor(number: groupKey)
    }

    private func deficiencyColor(for percentage: Double) -> Color {
        percentage < 0.25 ? .red : .orange
    }

    private var hasAnyWatchItems: Bool {
        !deficiencies.isEmpty || !highNutrients.isEmpty || !balances.isEmpty || !closedGaps.isEmpty
    }

    /// Low nutrients, then any that just closed, in one list so a chip keeps its place as it turns green.
    private var lowChips: [(deficiency: DeficientNutrient, isClosed: Bool)] {
        deficiencies.map { ($0, false) } + closedGaps.map { ($0, true) }
    }

    private func summaryText(lowCount: Int, highCount: Int, balanceCount: Int) -> String {
        var parts: [String] = []
        if lowCount > 0 { parts.append("\(lowCount) running low") }
        if highCount > 0 { parts.append("\(highCount) over the limit") }
        if balanceCount > 0 { parts.append("\(balanceCount) out of balance") }
        return parts.joined(separator: ", ") + " \(periodSuffix) — unlock to see which"
    }

    var body: some View {
        Group {
            if !recentFoods.isEmpty {
                if fixedPeriodTitle != nil && !hasLoaded {
                    // Until the first figures are in there's nothing to watch, which reads as
                    // "All nutrients on track". The dashboard's card has always started that way,
                    // far down the page. A fixed period is opened to read this card, so it waits
                    // for them. Something has to stand here meanwhile: the modifiers below start
                    // the work, and they don't run on nothing.
                    Color.clear.frame(height: 1)
                } else if !hasAnyWatchItems {
                    OnTrackCard()
                } else if subscriptionManager.isSubscribed || forceUnlocked {
                    WeeklyWatchCard()
                } else {
                    LockedWeeklyWatchCard(
                        lowCount: deficiencies.count,
                        highCount: highNutrients.count,
                        balanceCount: balances.count
                    )
                }
            }
        }
        .onChange(of: date, initial: true) {
            closedGaps = []
            gapsClosedOffScreen = []
            updateWeeklyNutrients()
        }
        .onChange(of: allConsumedFoods) { updateWeeklyNutrients(celebrateClosures: true) }
        .onAppear {
            isVisible = true
            closeGapsClosedOffScreen()
        }
        .onDisappear { isVisible = false }
        .sensoryFeedback(.success, trigger: celebrations)
        .onChange(of: balanceHiddenRaw) { updateWeeklyNutrients() }
        .onChange(of: balanceCustomRaw) { updateWeeklyNutrients() }
        .onChange(of: windowDays) { updateWeeklyNutrients() }
    }

    @ViewBuilder private func OnTrackCard() -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text("All nutrients on track")
                .font(.subheadline)
            Spacer()
        }
        .padding()
        .inCard(backgroundColor: .green)
    }

    @ViewBuilder private func LockedWeeklyWatchCard(lowCount: Int, highCount: Int, balanceCount: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(periodTitle)
                    .font(.subheadline.bold())
                Text(summaryText(lowCount: lowCount, highCount: highCount, balanceCount: balanceCount))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "lock.fill")
                .foregroundStyle(.white)
                .padding(6)
                .background { Circle().fill(Color.accentColor.gradient) }
        }
        .padding()
        .inCard(backgroundColor: .orange)
        .contentShape(Rectangle())
        .onTapGesture {
            premiumAnalytics.premiumFeatureTapped(feature: "weekly_nutrient_watch")
            showMarketingView = true
        }
        .sheet(isPresented: $showMarketingView) {
            MarketingView(trigger: .weeklyNutrientWatch)
        }
    }

    /// For the two lowest nutrients: "Magnesium: try pumpkin seeds (1 oz), cooked spinach (1 cup)
    /// or almonds (1 oz)".
    @ViewBuilder private func FoodsThatHelp() -> some View {
        let lines = deficiencies.prefix(2).compactMap { deficiency -> (String, String)? in
            GapFoods.sentence(deficiency.suggestions).map { (deficiency.name, $0) }
        }
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(lines, id: \.0) { name, foods in
                    Text("**\(name):** try \(foods)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, 2)
        }
    }

    @ViewBuilder private func WeeklyWatchCard() -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(periodTitle)
                    .font(.subheadline.bold())
                Spacer()
            }
            if let tapHint {
                Text(tapHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !lowChips.isEmpty {
                SubsectionLabel("Low", color: .orange)
                FlowLayout(spacing: 6) {
                    ForEach(lowChips, id: \.deficiency.id) { deficiency, isClosed in
                        TrendChip(deficiency.nutrient, id: deficiency.id) {
                            if isClosed {
                                ClosedGapChip(text: deficiency.name)
                            } else {
                                Chip(dotColor: deficiencyColor(for: deficiency.percentage), text: deficiency.name)
                            }
                        }
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                FoodsThatHelp()
            }

            if !highNutrients.isEmpty {
                SubsectionLabel("High", color: .red)
                FlowLayout(spacing: 6) {
                    ForEach(highNutrients) { high in
                        TrendChip(high.nutrient, id: high.id) {
                            Chip(dotColor: .red, text: high.name)
                        }
                    }
                }
            }

            if !balances.isEmpty {
                SubsectionLabel("Out of Balance", color: .purple)
                FlowLayout(spacing: 6) {
                    ForEach(balances) { balance in
                        Button {
                            selectedBalance = balance
                        } label: {
                            Chip(dotColor: .purple, text: "\(balance.name) · \(balance.ratioText)")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding()
        .inCard(backgroundColor: .orange)
        .sheet(item: $selectedBalance) { balance in
            BalanceInfoSheet(balance)
        }
    }

    /// A nutrient's chip, which opens its trend chart where the card allows it (see `chipsOpenTrends`).
    @ViewBuilder private func TrendChip<Content: View>(
        _ nutrient: Nutrient,
        id: String,
        @ViewBuilder chip: () -> Content
    ) -> some View {
        if chipsOpenTrends {
            NavigationLink {
                NutrientTrendView(nutrient: nutrient, colorPalette: colorPalette(for: id))
            } label: {
                chip()
            }
        } else {
            chip()
        }
    }

    @ViewBuilder private func BalanceInfoSheet(_ balance: NutrientBalanceResult) -> some View {
        let ratio = effectiveRatios.first { $0.id == balance.id }
        let contributions = balanceContributions[balance.id] ?? .empty

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        Image(systemName: "scalemass.fill")
                            .foregroundStyle(.purple)
                        Text(balance.name)
                            .font(.title2.bold())
                    }

                    HStack(spacing: 12) {
                        BalanceStat(title: "Your week", value: balance.ratioText, color: .purple)
                        BalanceStat(title: "Target", value: balance.targetText.replacingOccurrences(of: "Aim for ", with: ""), color: .green)
                    }

                    Text(balance.explanation)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let ratio, !contributions.isEmpty {
                        ContributingFoods(
                            label: ratio.numeratorLabel,
                            foods: contributions.numerator,
                            color: .purple
                        )
                        ContributingFoods(
                            label: ratio.denominatorLabel,
                            foods: contributions.denominator,
                            color: .green
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle("Balance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { selectedBalance = nil }
                        .bold()
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// The foods behind one side of the balance, so the user can see *what* to eat more or less
    /// of rather than only that the ratio is off.
    @ViewBuilder private func ContributingFoods(
        label: String,
        foods: [NutrientContribution],
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Top \(label) sources")
                .font(.caption.bold())
                .foregroundStyle(color)

            if foods.isEmpty {
                Text("Nothing logged \(periodSuffix)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 6) {
                    ForEach(foods) { food in
                        ContributingFoodRow(food, color: color)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func ContributingFoodRow(_ food: NutrientContribution, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(food.foodName)
                    .font(.caption)
                    .lineLimit(2)
                Spacer(minLength: 8)
                Text(food.amountText)
                    .font(.caption.bold())
                Text(food.shareText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: 38, alignment: .trailing)
            }
            GeometryReader { geometry in
                Capsule()
                    .fill(color.opacity(0.6))
                    .frame(width: max(2, geometry.size.width * food.share))
            }
            .frame(height: 4)
        }
    }

    @ViewBuilder private func BalanceStat(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.gray.opacity(0.12)))
    }

    @ViewBuilder private func SubsectionLabel(_ text: String, color: Color) -> some View {
        Text(text.uppercased())
            .font(.caption2.bold())
            .foregroundStyle(color)
    }

    @ViewBuilder private func Chip(dotColor: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.gray.opacity(0.15))
        )
        .foregroundStyle(Color.text)
    }

}

/// A nutrient that's no longer low: green, with a checkmark that draws itself in.
private struct ClosedGapChip: View {

    let text: String

    @State private var showsCheck = false

    var body: some View {
        HStack(spacing: 4) {
            ZStack {
                if showsCheck {
                    Image(systemName: "checkmark")
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                        .transition(.symbolEffect(.drawOn))
                }
            }
            .frame(width: 10)
            Text(text)
                .font(.caption)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.green.opacity(0.2))
        )
        .foregroundStyle(Color.text)
        .task {
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation { showsCheck = true }
        }
    }
}

#Preview("Subscriber") {
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }
    let _ = swinjectContainer.autoregister(UserService.self) { MockUserService(currentUser: .sample) }
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(PremiumAnalytics.self) { MockPremiumAnalytics() }

    NavigationStack {
        ScrollView {
            VStack {
                DashboardWeeklyNutrientWatchSection(
                    allConsumedFoods: [.dashboardSample],
                    date: .today
                )
            }
            .padding(.horizontal)
        }
    }
    .environmentObject(SubscriptionManager(isForScreenshots: true))
}

#Preview("Free user") {
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }
    let _ = swinjectContainer.autoregister(UserService.self) { MockUserService(currentUser: .sample) }
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(PremiumAnalytics.self) { MockPremiumAnalytics() }

    NavigationStack {
        ScrollView {
            VStack {
                DashboardWeeklyNutrientWatchSection(
                    allConsumedFoods: [.dashboardSample],
                    date: .today
                )
            }
            .padding(.horizontal)
        }
    }
    .environmentObject(SubscriptionManager(isForScreenshots: false))
}
