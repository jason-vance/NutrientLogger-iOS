//
//  DashboardView.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/7/25.
//

import SwiftUI
import SwiftData
import SwinjectAutoregistration

struct DashboardView: View {

    private static let streakMilestones: Set<Int> = [3, 7, 14, 30, 60, 90, 180, 365]

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview

    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var dataController: DataController
    @State private var showSearch: Bool = false

    @Inject private var remoteDatabase: RemoteDatabase
    @Inject private var engagementAnalytics: EngagementAnalytics
    @Inject private var subscriptionAnalytics: SubscriptionAnalytics
    @Inject private var userService: UserService

    @State private var date: SimpleDate = .today
    @State private var showDatePicker: Bool = false
    @Query private var consumedFoods: [ConsumedFood]

    @AppStorage("loggingStreakCount") private var loggingStreakCount: Int = 0
    @AppStorage("loggingStreakLastLoggedDate") private var loggingStreakLastLoggedDateRaw: Int = 0
    @AppStorage("loggingStreakLongestCount") private var loggingStreakLongestCount: Int = 0
    @AppStorage("lastAutoMarketingPromptDate") private var lastAutoMarketingPromptDateRaw: Int = 0
    @AppStorage(FirstDayRecapTrigger.hasShownKey) private var hasShownFirstDayRecap: Bool = false
    @AppStorage(ReviewRequestTrigger.lastRequestedDateKey) private var lastReviewRequestDateRaw: Int = 0
    @AppStorage(ReviewRequestTrigger.optedOutKey) private var hasOptedOutOfReviewRequests: Bool = false

    @State private var showAutoMarketingView: Bool = false
    @State private var firstDayRecap: FirstDayRecapRequest? = nil
    @State private var showScreenshotPersonalize = false
    @State private var showScreenshotFoodDetails = false
    @State private var screenshotMeal: Meal?
    @State private var showScreenshotCustomFood = false
    @State private var showScreenshotSupplementForm = false
    @State private var showScreenshotSupplementStack = false
    @State private var screenshotUsualDay: ScreenshotUsualDay?

    private struct ScreenshotUsualDay: Identifiable {
        let id = UUID()
        let day: UsualDayLoader.Day
    }
    @State private var screenshotMealToEdit: Meal?
    @State private var showScreenshotWeightEntry = false
    @State private var showScreenshotNutrientLibrary = false
    @State private var isFirstDayRecapWaitingForSearchToClose: Bool = false
    @State private var isReviewRequestWaitingForSearchToClose: Bool = false
    @State private var showStreakStats: Bool = false
    @State private var showLaunchOfferPaywall: Bool = false
    @State private var showCustomizeNutrients: Bool = false
    @State private var now: Date = .now

    @AppStorage("onboardingStartedAt") private var onboardingStartedAt: Double = 0
    @AppStorage(FirstFullDayTiming.loggedKey) private var hasLoggedFirstFullDay: Bool = false
    @AppStorage(DoneForToday.dateKey) private var doneForTodayDateRaw: Int = 0
    @AppStorage(JanuaryChallenge.lookDateKey) private var challengeLookDateRaw: Int = 0
    @AppStorage(JanuaryChallenge.reportedKey) private var challengeReportedRaw: Int = 0
    #if DEBUG
    @AppStorage(JanuaryChallenge.debugPreviewKey) private var previewsChallenge: Bool = false
    #endif
    @State private var challengeLook: JanuaryChallengeLookRequest?

    private var isInDiscountWindow: Bool {
        guard onboardingStartedAt > 0 else { return false }
        return Date.now.timeIntervalSince1970 - onboardingStartedAt < 24 * 3600
    }

    private var discountTimeRemaining: String {
        let seconds = max(0, 24 * 3600 - (now.timeIntervalSince1970 - onboardingStartedAt))
        let h = Int(seconds) / 3600
        let m = (Int(seconds) % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }

    private var todaysFoods: [ConsumedFood] {
        consumedFoods.filter { $0.dateLogged == .today }
    }

    private var loggingStreakStartDate: SimpleDate? {
        guard loggingStreakCount > 0,
              let lastLogged = SimpleDate(rawValue: UInt32(loggingStreakLastLoggedDateRaw))
        else { return nil }
        return lastLogged.adding(days: -(loggingStreakCount - 1))
    }

    private var loggedFoodToday: Bool {
        !todaysFoods.isEmpty
    }

    /// Whether today has every meal this user normally eats (see `FullLoggingDay`).
    private var isTodayFull: Bool {
        FullLoggingDay.isComplete(todaysFoods, on: .today, mealsPerDay: userService.currentUser.mealsPerDay)
    }

    /// Whether to offer "Done for today" (see `DoneForToday`).
    private var offersDoneForToday: Bool {
        // First, so that once the recap has been shown, which is nearly always, no foods are read.
        guard !hasShownFirstDayRecap else { return false }
        return DoneForToday.isOffered(
            isViewingToday: date == .today,
            hasLoggedFoodToday: loggedFoodToday,
            isFullLoggingDay: isTodayFull,
            hasShownFirstDayRecap: hasShownFirstDayRecap
        )
    }

    /// The user says today is finished though it isn't full by their meal count: show the recap
    /// now, and count this as their first full day.
    private func doneForTodayTapped() {
        doneForTodayDateRaw = Int(SimpleDate.today)
        recordFirstFullDay(completedBy: .doneButton)
        presentFirstDayRecap()
        // Today now earns tomorrow's nutrient tip, and the first-week reminder has done its job.
        NotificationCoordinator.reschedule(modelContext: modelContext)
    }

    /// The January challenge's days, if today is one of them. A debug build can run it now over
    /// a stand-in period, since January can't be waited for.
    private var challengePeriod: JanuaryChallenge.Period? {
        #if DEBUG
        if previewsChallenge { return JanuaryChallenge.previewPeriod(containing: .today) }
        #endif
        return JanuaryChallenge.period(containing: .today)
    }

    /// Where the user stands in the January challenge (see `JanuaryChallenge`). Nil outside its
    /// days, which is most of the year and costs no pass over the log, and in App Store screenshots.
    private var challengeProgress: JanuaryChallenge.Progress? {
        guard !DataController.isScreenshots, let period = challengePeriod else { return nil }
        return JanuaryChallenge.progress(
            consumedFoods,
            mealsPerDay: userService.currentUser.mealsPerDay,
            in: period,
            today: .today,
            lookDateRaw: challengeLookDateRaw
        )
    }

    /// Opens the look at the challenge's seven days. Opening it uses it up: it can be opened
    /// again for the rest of today and not after (see `JanuaryChallenge.status`).
    private func openChallengeLook() {
        // Worked out again and not taken from the card: a card left on screen overnight is
        // yesterday's, and its look may have been used up then.
        guard let progress = challengeProgress, progress.status == .lookReady else { return }
        // Day 7 goes out before the look it leads to.
        reportChallengeDays()
        let today = Int(SimpleDate.today)
        if challengeLookDateRaw != today {
            challengeLookDateRaw = today
            engagementAnalytics.januaryChallengeLookOpened(isSubscribed: subscriptionManager.isSubscribed)
        }
        let days = Set(progress.fullDays)
        challengeLook = JanuaryChallengeLookRequest(foods: consumedFoods.filter { days.contains($0.dateLogged) })
    }

    /// Sends `january_challenge_day` for each full day counted since the last time. Called
    /// whenever the count may have gone up: today's food changing is the usual way, but a day
    /// also fills in when food is added to an earlier one or the meals-a-day setting changes.
    private func reportChallengeDays() {
        guard let progress = challengeProgress, progress.status != .hidden else { return }
        let days = JanuaryChallenge.unreportedDays(
            fullDayCount: progress.fullDays.count,
            period: progress.period,
            reportedRaw: challengeReportedRaw
        )
        guard !days.isEmpty else { return }
        days.forEach { engagementAnalytics.januaryChallengeDayCompleted(day: $0) }
        challengeReportedRaw = JanuaryChallenge.reportedRaw(
            fullDayCount: progress.fullDays.count,
            period: progress.period
        )
    }

    private func updateLoggingStreak() {
        let store = LoggingStreakStore()
        let previousCount = loggingStreakCount
        let streak = store.load().updated(loggedToday: loggedFoodToday)

        loggingStreakCount = streak.count
        loggingStreakLastLoggedDateRaw = streak.lastLoggedDate.map { Int($0) } ?? 0

        store.save(streak)

        if streak.count > previousCount && Self.streakMilestones.contains(streak.count) {
            engagementAnalytics.streakMilestoneReached(days: streak.count)
        }
    }

    /// Returns true when the paywall was shown.
    private func checkAutoMarketingPrompt() -> Bool {
        let isFullDay = isTodayFull
        let lastShown = SimpleDate(rawValue: UInt32(lastAutoMarketingPromptDateRaw))

        guard AutoMarketingPromptTrigger.shouldShow(
            isFullLoggingDay: isFullDay,
            isSubscribed: subscriptionManager.isSubscribed,
            lastShownDate: lastShown
        ) else { return false }

        lastAutoMarketingPromptDateRaw = Int(SimpleDate.today)
        showAutoMarketingView = true
        return true
    }

    /// Asks for an App Store rating on a full day once food has been logged on three days (see
    /// `ReviewRequestTrigger`). Like the first-day recap, it waits until the user is back from search.
    private func checkReviewRequest() {
        guard ReviewRequestTrigger.shouldRequest(
            loggedDayCount: ReviewRequestTrigger.loggedDayCount(consumedFoods),
            isFullLoggingDay: isTodayFull,
            sawRecapOrPaywallThisSession: PromptSession.sawRecapOrPaywall,
            lastRequestedDate: SimpleDate(rawValue: UInt32(lastReviewRequestDateRaw)),
            hasOptedOut: hasOptedOutOfReviewRequests
        ) else { return }

        // Marked now so logging another food before search closes doesn't queue a second request.
        lastReviewRequestDateRaw = Int(SimpleDate.today)
        if showSearch {
            isReviewRequestWaitingForSearchToClose = true
        } else {
            presentReviewRequest()
        }
    }

    private func presentReviewRequest() {
        isReviewRequestWaitingForSearchToClose = false
        Task {
            // Let the dashboard settle so the prompt doesn't land mid-animation.
            try? await Task.sleep(for: .milliseconds(600))
            guard !showSearch else {
                isReviewRequestWaitingForSearchToClose = true  // went straight back into search
                return
            }
            engagementAnalytics.reviewRequested(
                streakDays: loggingStreakCount,
                loggedDays: ReviewRequestTrigger.loggedDayCount(consumedFoods)
            )
            requestReview()
        }
    }

    /// Returns true when the first-day recap is due, in which case it stands in for the generic
    /// paywall. While the user is still in search adding foods it waits until they come back here.
    /// App Store screenshot mode only. See `ScreenshotScene`.
    private func openScreenshotScene() {
        switch ScreenshotScene.current {
        case .firstDayRecap: firstDayRecap = FirstDayRecapRequest(foods: ScreenshotScene.demoDayFoods)
        case .personalize: showScreenshotPersonalize = true
        case .foodDetails: showScreenshotFoodDetails = true
        case .logMeal: screenshotMeal = try? modelContext.fetch(FetchDescriptor<Meal>()).first
        case .customFood: showScreenshotCustomFood = true
        case .supplementForm: showScreenshotSupplementForm = true
        case .supplementStack: showScreenshotSupplementStack = true
        case .usualDayResult:
            Task {
                let day = await UsualDayLoader.load(
                    ScreenshotScene.demoUsuals,
                    diet: ScreenshotScene.diet ?? .carnivore,
                    rdiLibrary: swinjectContainer~>NutrientRdiLibrary.self,
                    remoteDatabase: remoteDatabase
                )
                screenshotUsualDay = ScreenshotUsualDay(day: day)
            }
        case .editMeal: screenshotMealToEdit = try? modelContext.fetch(FetchDescriptor<Meal>()).first
        case .logWeight: showScreenshotWeightEntry = true
        case .nutritionSettings: showCustomizeNutrients = true
        case .nutrientLibrary: showScreenshotNutrientLibrary = true
        case .search: showSearch = true
        case .weeklyWatch, .vitamins, .body, .profile, nil: break
        }
    }

    private func checkFirstDayRecap() -> Bool {
        guard FirstDayRecapTrigger.shouldShow(
            isFullLoggingDay: isTodayFull,
            hasShownBefore: hasShownFirstDayRecap
        ) else { return false }

        if showSearch {
            isFirstDayRecapWaitingForSearchToClose = true
        } else {
            presentFirstDayRecap()
        }
        return true
    }

    private func presentFirstDayRecap() {
        isFirstDayRecapWaitingForSearchToClose = false
        hasShownFirstDayRecap = true
        PromptSession.recapOrPaywallShown()
        // Counts as this month's automatic paywall, so the generic one doesn't follow it.
        lastAutoMarketingPromptDateRaw = Int(SimpleDate.today)
        firstDayRecap = FirstDayRecapRequest(foods: todaysFoods)
    }

    private func checkFirstFullDay() {
        guard !hasLoggedFirstFullDay, isTodayFull else { return }
        recordFirstFullDay(completedBy: .meals)
    }

    /// Logs `first_full_day_logged` once, on the user's first-ever full day.
    private func recordFirstFullDay(completedBy completion: FirstFullDayCompletion) {
        guard !hasLoggedFirstFullDay else { return }
        hasLoggedFirstFullDay = true
        // Someone who had full days before this was measured isn't a new user's first day.
        guard !FullLoggingDay.hasEarlierFullDay(
            consumedFoods, before: .today, mealsPerDay: userService.currentUser.mealsPerDay
        ) else { return }
        let now = Date.now
        engagementAnalytics.firstFullDayLogged(
            minutesSinceOnboarding: FirstFullDayTiming.minutes(onboardingStartedAt: onboardingStartedAt, now: now),
            dayNumber: FirstFullDayTiming.dayNumber(onboardingStartedAt: onboardingStartedAt, now: now),
            foodCount: todaysFoods.count,
            completedBy: completion.rawValue
        )
    }

    private func onTodaysFoodsChanged() {
        updateLoggingStreak()
        checkFirstFullDay()
        reportChallengeDays()
        if !checkFirstDayRecap() && !checkAutoMarketingPrompt() {
            checkReviewRequest()
        }
        NotificationCoordinator.reschedule(modelContext: modelContext)
    }

    private var todaysConsumedFoods: [ConsumedFood] {
//        return FoodItem.sampleFoods
//            .map {
//                ConsumedFood(
//                    fdcId: $0.fdcId,
//                    name: $0.name,
//                    portionAmount: $0.amount,
//                    portionGramWeight: $0.gramWeight,
//                    portionName: $0.portionName,
//                    dateLogged: .today,
//                    mealTime: $0.mealTime!
//                )
//            }
        
        consumedFoods
            .filter { $0.dateLogged == date }
            .sorted { $0.name < $1.name }
    }
    
    @State private var foodItems: [FoodItem] = []
    @State private var aggregator: NutrientDataAggregator?

    private func fetchFoods() {
//        foodItems = FoodItem.sampleFoods
//        return;
        
        Task {
            foodItems = todaysConsumedFoods
                .compactMap { consumedFood in
                    do {
                        var food = try remoteDatabase.getFood(String(consumedFood.fdcId))
                        food = try food?.applyingPortion(consumedFood.portion)
                        food?.dateLogged = consumedFood.dateLogged
                        food?.mealTime = consumedFood.mealTime
                        return food
                    } catch {
                        print("Failed to fetch food with id \(consumedFood.fdcId): \(error)")
                    }
                    return nil
                }
            aggregator = NutrientDataAggregator(foodItems)
        }
    }
    
    var navigationTitle: String {
        let date = Date.now
        
        let hour = Calendar.current.component(.hour, from: date)
        
        if hour >= 0 && hour < 2 {
            return "Try Sleep?"
        } else if hour >= 2 && hour < 12 {
            return "Good Morning"
        } else if hour >= 12 && hour < 17 {
            return "Good Afternoon"
        } else if hour >= 17 && hour < 22 {
            return "Good Evening"
        } else {
            return "Up Late?"
        }
    }
    
    var body: some View {
        // Worked out once per pass: in January it reads the month's log.
        let challenge = date == .today ? challengeProgress : nil
        ScrollViewReader { proxy in ScrollView {
            VStack {
                PremiumCTARow(trigger: .smartPaywall, size: .small)
                    .padding(.horizontal)
                if isInDiscountWindow && !subscriptionManager.isSubscribed {
                    LaunchDiscountBanner()
                        .padding(.horizontal)
                }
                StreakCardView(count: loggingStreakCount, unit: "Day", milestones: Self.streakMilestones, onTap: { showStreakStats = true })
                    .padding(.horizontal)
                if let challenge, challenge.status != .hidden {
                    JanuaryChallengeCard(
                        status: challenge.status,
                        diet: userService.currentUser.dietPreset,
                        mealsPerDay: userService.currentUser.mealsPerDay,
                        openLook: openChallengeLook
                    )
                    .padding(.horizontal)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                if offersDoneForToday {
                    DoneForTodayCard(action: doneForTodayTapped)
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                DashboardNutrientSections(date: date, foods: foodItems, consumedFoods: todaysConsumedFoods, allConsumedFoods: consumedFoods)
            }
        }
        .readableContentWidth()
        .task { await ScreenshotScene.scrollIfNeeded(proxy) }
        }
        .toolbar { Toolbar() }
        .navigationTitle(Text(navigationTitle))
        .task { await subscriptionManager.checkSubscriptionTransitions(analytics: subscriptionAnalytics) }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { now = $0 }
        .fullScreenCover(isPresented: $showLaunchOfferPaywall) {
            MarketingView(trigger: .smartPaywall)
        }
        .onChange(of: todaysConsumedFoods, initial: true) { fetchFoods() }
        .onChange(of: todaysFoods, initial: true) { _, _ in onTodaysFoodsChanged() }
        .onChange(of: challenge?.fullDays.count) { _, _ in reportChallengeDays() }
        .animation(.snappy, value: date)
        .animation(.snappy, value: offersDoneForToday)
        .animation(.snappy, value: challenge?.status)
        .animation(.snappy, value: todaysConsumedFoods)
        .animation(.snappy, value: foodItems)
        .navigationDestination(isPresented: $showSearch) {
            FoodSearchView(onFoodSaved: { foodItem, portion in
                try FoodSaver.forConsumedFoods(modelContext: modelContext).saveFoodItem(foodItem, portion)
                DispatchQueue.main.async {
                    dataController.updateDailySummary()
                }
            })
        }
        .fullScreenCover(isPresented: $showAutoMarketingView) {
            MarketingView(trigger: .smartPaywall)
        }
        .onChange(of: showSearch) { _, isShowingSearch in
            guard !isShowingSearch else { return }
            if isReviewRequestWaitingForSearchToClose {
                presentReviewRequest()
            }
            guard isFirstDayRecapWaitingForSearchToClose else { return }
            Task {
                // Let the back navigation finish before presenting.
                try? await Task.sleep(for: .milliseconds(600))
                guard !showSearch else { return }  // went straight back into search
                presentFirstDayRecap()
            }
        }
        .sheet(item: $firstDayRecap) { request in
            FirstDayRecapView(foods: request.foods)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $challengeLook) { look in
            JanuaryChallengeLookView(foods: look.foods, diet: userService.currentUser.dietPreset)
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showScreenshotPersonalize) {
            OnboardingPersonalizationView(
                diet: .constant(ScreenshotScene.diet ?? .carnivore),
                concern: .constant(.generalHealth),
                mealsPerDay: .constant(.default),
                onContinue: {}
            )
        }
        .task { openScreenshotScene() }
        .navigationDestination(isPresented: $showScreenshotFoodDetails) {
            FoodDetailsView(mode: .searchResult(fdcId: ScreenshotScene.sampleFoodFdcId), onFoodSaved: { _, _ in })
        }
        .navigationDestination(item: $screenshotMeal) { meal in
            LogMealView(meal: meal)
        }
        .navigationDestination(item: $screenshotMealToEdit) { meal in
            EditMealView(mealToEdit: meal)
        }
        .sheet(isPresented: $showScreenshotWeightEntry) { WeightEntrySheet() }
        .navigationDestination(isPresented: $showScreenshotNutrientLibrary) { NutrientLibraryView() }
        .sheet(isPresented: $showScreenshotCustomFood) {
            NavigationStack {
                CreateCustomFoodView(initialName: "Homemade Granola") { _ in }
            }
            .environmentObject(CustomFoodDatabase.shared)
        }
        .sheet(isPresented: $showScreenshotSupplementForm) {
            NavigationStack {
                CreateCustomFoodView(initialName: "Vitamin D3 50 mcg", startsAsSupplement: true) { _ in }
            }
            .environmentObject(CustomFoodDatabase.shared)
        }
        .sheet(isPresented: $showScreenshotSupplementStack) {
            SupplementStackSheet(logDate: .today)
                .environmentObject(ScreenshotScene.supplementDatabase)
        }
        .fullScreenCover(item: $screenshotUsualDay) { usualDay in
            OnboardingPersonalResultView(day: usualDay.day, onContinue: {})
        }
        .sheet(isPresented: $showDatePicker) {
            DatePicker(
                "Date",
                selection: .init(
                    get: { date.toDate() ?? .now },
                    set: { date = SimpleDate(date: $0)! }
                ),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .padding(.horizontal)
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showStreakStats) {
            StreakStatsView(
                title: "Daily Logging",
                count: loggingStreakCount,
                unit: "Day",
                longestCount: loggingStreakLongestCount,
                startDate: loggingStreakStartDate,
                milestones: Self.streakMilestones
            )
        }
        .sheet(isPresented: $showCustomizeNutrients) {
            NutritionSettingsSheet()
        }
    }
    
    @ToolbarContentBuilder private func Toolbar() -> some ToolbarContent {
        ToolbarItem(placement: .principal) {
            DateButton()
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showCustomizeNutrients = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showSearch = true
            } label: {
                Image(systemName: "magnifyingglass")
            }
        }
    }

    @ViewBuilder private func DateButton() -> some View {
        HStack {
            DecrementDateButton()
            Button {
                showDatePicker = true
            } label: {
                Text(date.formatted())
                    .frame(minWidth: 120)
            }
            IncrementDateButton()
        }
        .bold()
        .sensoryFeedback(.selection, trigger: date)
    }
    
    @ViewBuilder private func DecrementDateButton() -> some View {
        Button {
            date = date.adding(days: -1)
        } label: {
            Image(systemName: "chevron.backward")
        }
    }
    
    @ViewBuilder private func IncrementDateButton() -> some View {
        Button {
            date = date.adding(days: 1)
        } label: {
            Image(systemName: "chevron.forward")
        }
    }
    
    @ViewBuilder private func LoggingInstructions() -> some View {
        ContentUnavailableView(
            "Feeling Hungry?",
            systemImage: "face.smiling.inverse",
            description: Text("You haven't logged anything yet today. Tap the search icon to find foods and add them to your log!")
        )
        .listRowDefaultModifiers()
    }

    @ViewBuilder private func LaunchDiscountBanner() -> some View {
        HStack(spacing: 12) {
            Image(systemName: "clock.fill")
                .foregroundStyle(Color.accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text("Launch offer ends in \(discountTimeRemaining)")
                    .font(.subheadline.bold())
                Text("Upgrade at a discount before it expires")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Upgrade") {
                showLaunchOfferPaywall = true
            }
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.accentColor)
            .clipShape(Capsule())
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.accentColor.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.accentColor.opacity(0.3), lineWidth: 1)
                )
        )
    }

}

/// "Done for today? See what it was short on." See `DoneForToday` for when it's offered.
private struct DoneForTodayCard: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Done for today?")
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text("See what it was short on.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding()
            .inCard(backgroundColor: .accentColor)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// Snapshot of the day's foods for the first-day recap, so the sheet is built with them.
private struct FirstDayRecapRequest: Identifiable {
    let id = UUID()
    let foods: [ConsumedFood]
}

// Snapshot of the food logged on the January challenge's seven days, for the look at them.
private struct JanuaryChallengeLookRequest: Identifiable {
    let id = UUID()
    let foods: [ConsumedFood]
}

#Preview {
    let _ = swinjectContainer.autoregister(RemoteDatabase.self) { RemoteDatabaseForScreenshots() }
    let _ = swinjectContainer.autoregister(UserService.self) { UserServiceForScreenshots() }
    let _ = swinjectContainer.autoregister(NutrientRdiLibrary.self) { UsdaNutrientRdiLibrary.create() }
    let _ = swinjectContainer.autoregister(EngagementAnalytics.self) { MockEngagementAnalytics() }
    let _ = swinjectContainer.autoregister(SubscriptionAnalytics.self) { MockSubscriptionAnalytics() }

    NavigationStack {
        DashboardView()
    }
    .environmentObject(SubscriptionManager(isForScreenshots: true))
}
