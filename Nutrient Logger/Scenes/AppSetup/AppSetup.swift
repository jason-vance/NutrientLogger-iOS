//
//  AppSetup.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/7/25.
//

import Foundation
import RijndaelSwift
import SwinjectAutoregistration
import Firebase

class AppSetup {

    /// The one run of `doSetup()`. The setup screen usually starts it. The Apple Watch connection
    /// can get there first: its session is ready within moments of launch, and a watch log can wake
    /// this app in the background, where the setup screen never appears.
    @MainActor private static let setup = RunOnce { await doSetup() }

    /// Whether the app's services (analytics, the user, the food database) are registered yet.
    /// Resolving one before then crashes (`~>` force-unwraps).
    @MainActor static var isSetUp: Bool { setup.isDone }

    /// Runs the setup if nobody has started it, and waits for it to finish.
    @MainActor static func ensureSetUp() async {
        await setup.run()
    }

    private static func doSetup() async {
        migrateExistingUserPastOnboarding()

        #if !DEBUG
        FirebaseApp.configure()
        #endif

        registerNutrientRdiLibrary()
        await registerRemoteDatabase()

        if DataController.isScreenshots {
            setupMocksForScreenshots()
            await MainActor.run {
                ScreenshotDataSeeder.seed(into: DataController.shared.container.mainContext)
            }
        } else {
            setupAnalytics()
            await registerUserService()
        }
    }

    // Silently marks onboarding complete for users who installed before it existed.
    // Gated on !hasStartedOnboarding so a user killed mid-onboarding is not skipped.
    private static func migrateExistingUserPastOnboarding() {
        let defaults = UserDefaults.standard
        let hasLaunched = defaults.bool(forKey: "hasLaunchedAppBefore")
        let hasCompleted = defaults.bool(forKey: "hasCompletedOnboarding")
        let hasStarted = defaults.bool(forKey: "hasStartedOnboarding")
        if hasLaunched && !hasCompleted && !hasStarted {
            defaults.set(true, forKey: "hasCompletedOnboarding")
        }
    }

    private static func setupMocksForScreenshots() {
        let analytics = DefaultAnalytics(analyticsEngine: MockAnalyticsEngine())
        swinjectContainer.autoregister(NutrientLoggerAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserProfileAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserMealsAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserMealAnalytics.self) { analytics }
        swinjectContainer.autoregister(ConsumedFoodSaverAnalytics.self) { analytics }
        swinjectContainer.autoregister(SubscriptionAnalytics.self) { analytics }
        swinjectContainer.autoregister(EngagementAnalytics.self) { analytics }
        swinjectContainer.autoregister(PremiumAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserService.self) { UserServiceForScreenshots() }
    }
    
    private static func registerNutrientRdiLibrary() {
        let library = UsdaNutrientRdiLibrary.create()
        swinjectContainer.autoregister(NutrientRdiLibrary.self) { library }
    }
    
    private static func registerUserService() async {
        let userService = await DefaultUserService.create()
        swinjectContainer.autoregister(UserService.self) { userService }
    }
    
    private static func registerRemoteDatabase() async {
        let fdc = try! await BundledFdcDatabase()
        let composite = await CompositeRemoteDatabase(fdc: fdc, custom: .shared)
        swinjectContainer.autoregister(RemoteDatabase.self) { composite }
        // The Weekly Nutrient Watch's food suggestions read 77 foods the first time; start now so
        // the Nutrition tab's first check doesn't wait on them.
        Task.detached(priority: .userInitiated) {
            GapFoodSuggester.shared.prepare(remoteDatabase: composite)
        }
    }
    
    fileprivate static func setupAnalytics() {
        #if DEBUG
        let analytics = DefaultAnalytics(analyticsEngine: MockAnalyticsEngine())
        #else
        let analytics = DefaultAnalytics(analyticsEngine: FirebaseAnalytics())
        #endif
        
        swinjectContainer.autoregister(NutrientLoggerAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserProfileAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserMealsAnalytics.self) { analytics }
        swinjectContainer.autoregister(UserMealAnalytics.self) { analytics }
        swinjectContainer.autoregister(ConsumedFoodSaverAnalytics.self) { analytics }
        swinjectContainer.autoregister(SubscriptionAnalytics.self) { analytics }
        swinjectContainer.autoregister(EngagementAnalytics.self) { analytics }
        swinjectContainer.autoregister(PremiumAnalytics.self) { analytics }
    }
}
