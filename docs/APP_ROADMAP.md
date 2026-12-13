# Nutrient Logger — Release Roadmap
*Starting point: v3.6 (current) | Generated June 2026 | Revised June 2026 after App Store review analysis*

The goal of this roadmap is to convert a high-download, low-revenue app into a sustainable subscription business. Each release is scoped to be shippable in roughly 1–3 weeks of part-time work. Non-code tasks are included because they're often where releases fail commercially even when the code is solid.

**Testing convention:** Test coverage is currently thin (~9 test files, mostly Domain/FoodModels). Starting with v3.6, each new feature that includes non-trivial logic (streaks, goals, chart aggregation, etc.) should ship with unit tests covering that logic — especially date-boundary, precedence/fallback, and aggregation edge cases. Don't retrofit later.

---

## v3.6 — "Foundation" *(~1 week)* ✅ Done
**Theme:** Zero-risk revenue improvements. No new code features, just fixing what's already broken about the business model.

### Code
- [x] Reorder subscription products on the paywall — **show yearly plan first** (highest LTV, should be the default)
- [x] Rewrite `MarketingView` copy (see `STRATEGY.md` for suggested text — lead with offline/privacy, name specific features, remove "Helping me feed my family")
- [x] Add yearly plan savings callout (e.g. "Save 60% vs monthly")
- [x] Add simple **logging streak counter** to the Dashboard header (day count + flame icon). No notifications yet — just the visual. Store streak in UserDefaults; reset if no foods logged by midnight.

### App Store Connect
- [x] **Raise subscription prices:**
  - Monthly: $0.99 → $1.99
  - Yearly: $1.99 → $9.99
  - *(Existing subscribers are grandfathered automatically)*
- [x] Update subscription display names and descriptions in ASC to match new paywall copy
- [x] Verify free trial is active and set to 7 days on both products

### Store Listing
- [x] Update **app subtitle** — current is likely generic; test "Offline Micronutrient & Vitamin Tracker"
- [x] Update **keyword field** — add: `micronutrient`, `vitamin tracker`, `mineral log`, `offline food log`, `nutrient deficiency`; drop low-volume generic terms like `food` or `health`
- [x] Update **description** to open with the offline/privacy angle and name the micronutrient depth as the key differentiator vs. MyFitnessPal/Cronometer
- [x] Update **What's New** text to mention price includes 7-day free trial

---

## v3.7 — "Habit Loop" *(~2 weeks)* ✅ Done
**Theme:** Push notifications and streak protection. The single highest-ROI retention investment.

### Code
- [x] Request notification permission during onboarding (post-setup, not on first launch)
- [x] **Daily logging reminder** — user sets a preferred time (e.g. "Remind me at 7pm if I haven't logged dinner"). Default: 8pm. Fire only if no food logged since noon.
- [x] **Streak-at-risk notification** — fire at 9pm if streak > 3 days and nothing logged today ("Don't break your 5-day streak! Log something before midnight.")
- [x] Persist streak to iCloud (via `NSUbiquitousKeyValueStore`) so it survives app reinstalls
- [x] **Smarter paywall trigger** — show `MarketingView` after the user completes their first full logging day (all 3 meal times have at least 1 food), not just from settings. Only show once per 30 days if dismissed.

### App Store Connect
- [x] No product changes needed

### Store Listing
- [x] Add new screenshot showing streak counter on dashboard
- [x] Add notification permission prompt to onboarding screenshots if applicable
- [x] Update **What's New**: "Daily reminders and streak tracking to build a lasting nutrition habit"

---

## v3.8 — "Log Anything" *(~2–3 weeks)* ✅ Done
**Theme:** Custom food entry. App Store review analysis (20 reviews, Nov 2020–Aug 2024) showed the app's negative reviews aren't about value — they're almost all "the data is great but I can't log what I'm actually eating." Manual food entry is the single most-requested feature and the biggest driver of 1-star reviews, so it leads the roadmap now.

### Code
- [x] **Manual/custom food entry** — when search comes up empty, let the user create a food from scratch: name, serving unit/size, and nutrient values (calories, macros, and as many tracked micronutrients as they want to fill in; unfilled nutrients default to 0/unknown rather than blocking save)
  - New `CustomFood`-style model + local persistence
  - Surface custom foods as a result type in `FoodSearchView` alongside Recently Logged / FDC / User Meals
  - Allow editing and deleting custom foods later
- [x] **Saveable custom foods** — once created, a custom food is reusable (covers the "save my daily smoothie and reuse it" request), which falls naturally out of the model above
- [x] **Delete whole meal** — add a delete action on the meal header in `ConsumedMealsView` to remove every food logged under one meal time in a single action
- [x] Audit `NutrientInfoView` content coverage — make sure every tracked nutrient (including edge cases like Ash) has a plain-language explanation of what it is and what too-high/too-low means; fill any gaps
- [x] Add unit tests for custom food persistence and nutrient calculation with partially-filled nutrient data

### App Store Connect
- [x] No product changes needed

### Store Listing
- [x] New screenshot: custom food entry screen
- [x] Update **What's New**: "Can't find a food? Add it yourself — and save it for next time."
- [x] Update description: "log anything — search our database or add your own"

---

## v3.9 — "Set Your Targets" *(~2 weeks)* ✅ Done
**Theme:** Calorie/macro goal setting, plus a food-search quality pass. Goal-setting is prerequisite groundwork for v3.11's trend charts; search-matching fixes were called out repeatedly in review feedback and are a quick, contained win while `FoodSearchView` is already in scope.

### Code
- [x] **Improve food search matching** — reduce false-positive matches surfaced in reviews (e.g. searching "peas" returning peaches/pears) and improve discoverability for items that currently require unintuitive search terms (e.g. cinnamon only found via "spice, cinnamon")
- [x] **Calorie/macro goal setting** — confirmed missing (see `UserProfileView.swift` TODO at line 42; `User` model has no goal fields). Scope as its own feature, not a quick audit:
  - Add persisted goal fields to the `User` model (daily calorie target, optional macro targets)
  - Add UI in `UserProfileView` to set/edit goals, with sensible RDI-derived defaults
  - Update dashboard comparisons to use custom goals when set, falling back to RDI/USDA values otherwise
  - This is prerequisite groundwork for v3.11 trend charts (need a target line to plot against)
  - Add unit tests for goal precedence logic (custom goal vs. RDI fallback) and any date-boundary handling
- [x] **Extend goal setting to all micronutrients** — collapsible sections with full nutrient coverage, RDI override per nutrient
- [x] Fix `ConsumedNutrientChart` crash, ln 114 when `nutrientFoodPairs` is empty

### App Store Connect
- [x] No product changes needed

### Store Listing
- [x] Update **What's New**: "Set your own calorie and macro goals — see how today compares"
- [x] Update description to mention custom goal setting

---

## v3.10 — "Scan" *(~2 weeks)* ✅ Done
**Theme:** Barcode scanner, on its own. Removes the biggest remaining logging friction for packaged foods, and pairs naturally with v3.8's custom-food entry as the fallback for anything a scan doesn't find. This is a marquee feature that will show up in reviews and word-of-mouth.

### Code
- [x] Implement **barcode scanner** using `AVFoundation` (no third-party SDK needed)
- [x] Look up scanned UPC/EAN against a barcode-to-FDC mapping. Options:
  - Open Food Facts API (free, large, open source) — best starting point
  - USDA FDC branded foods database (already partially in `fdc_legacy.db` — check coverage)
- [x] Add camera permission usage description to `Info.plist`
- [x] Add barcode scan button to `FoodSearchView` toolbar (next to the search field)
- [x] Handle "not found" gracefully — fall back to manual search, and from there to the v3.8 custom-food-entry flow as the ultimate fallback
- [x] **Analytics:** Track barcode scan success/failure rate, scan-to-log conversion, and "not found" fallback path taken (manual search vs. custom food entry)

### App Store Connect
- [x] Add camera permission justification (required for App Review)

### Store Listing
- [x] New **feature screenshot**: barcode scanner in action
- [x] Add "Scan barcodes" to feature list in description
- [x] Update **What's New**: "New: Scan any barcode to instantly log packaged foods"
- [x] Consider **A/B test** on first screenshot (current vs. barcode scan as hero image) — this is now a visual hook that competing apps lead with

---

## v3.11 — "Premium Depth" *(~3 weeks)*
**Theme:** Give subscribers concrete reasons they can't get elsewhere. Creates tangible value separation between free and premium tiers.

### Code
- [x] **7-day and 30-day nutrient trend charts** (premium only)
  - Aggregate `ConsumedFood` history by day for any selected nutrient
  - Reuse/extend `ConsumedNutrientChart.swift` which already exists
  - Show vs. RDI target line
  - Gate behind `subscriptionManager.isSubscribed`
- [x] **Apple Health integration**
  - Write consumed calories, protein, fat, carbs, water to `HKHealthStore`
  - Request read permission for weight (to populate user profile automatically)
  - Add toggle in `UserProfileView` to enable/disable sync
- [x] **Weight tracking**
  - `WeightUnit.swift` already exists in Domain — build the UI on top of it
  - Simple log view: date + weight entry, chart over time
  - Sync weight entries to Apple Health if integration is enabled
- [x] Update paywall copy to list the three new premium features specifically
- [x] **Analytics:** Track premium feature tap when not subscribed (trend charts, Health sync, weight tracking), chart nutrient selection frequency, and Health sync enable/disable rate
- [x] Random improvements
  1. Auto-select meal time when logging food based on time of day
  2. Body measurement streak (weekly streak on Body tab, kept alive by logging at least once per week)

### App Store Connect
- [x] No subscription product changes needed
- [x] Ensure HealthKit capability is added in the App ID (entitlements)

### Store Listing
- [x] New screenshots showing trend charts and weight tracking
- [x] Update description premium features section
- [x] **What's New**: "Premium: nutrient trend charts, weight tracking, and Apple Health sync"
- [ ] Submit for **App Store feature consideration** (apple.com/search) — HealthKit integration makes this more likely to be featured in Health & Fitness

---

## v4.0 — "New Chapter" *(~4–6 weeks)*
**Theme:** Major milestone release. Justifies a full store listing refresh, potential press mention, and a reason for lapsed users to return. Version 4.0 signals maturity and intentional investment.

### Code
- [x] Update website features, etc for v3.11.
- [x] **Visual Identity**
  1. [x] App-wide accent color? (currently .systemBlue, not really integrated anywhere except as tint/accent. Should it be a more primary part of the UI?) No
  2. [x] Remove favorite color setting from profile
- [ ] **Navigation & Tab Restructure** (still needs some planning)
  1. [x] Dashboard should probably be renamed "Nutrition"
  2. [x] Food search moved to nutrition tab
- [x] **Engagement & Gamification**
  1. [x] Daily Streak is moved into a Nutition tab card
  2. [x] Weekly Streak is moved into a Body tab card 
  3. [x] Streak cards - animations on increment and milestone
  4. [x] Tap streak card for streak stats
  5. [x] Make water logging a more exciting part of nutrition logging (trend charts like other nutrients, animations would be nice, quick log)
- [x] **Body Metrics & Goals**
  1. [x] Choose a more active looking icon for the tab bar
  2. [x] Basic tracking is not premium gated but goals and everything based on goals is premium
  3. [x] More body metrics (optional, BMI, waist circumference, healthkit read/write)
  4. [x] Ability to select and order which metrics are on the body tab (per metric on/off toggle)
  5. [x] Body goals deadline (calculate required weekly rate of change, pace tracker, linear(or maybe fancier based on their past performance) projected trajectory on body metric chart(s))
  6. [x] calculate BMR from current stats (weight, height, age, sex), then show a TDEE-based calorie target that would move you toward your goal weight by your deadline
  7. [x] Change chart time frames (1,3,6,12 months)
  8. [x] Move body settings from profile to body tab settings
  9. [x] Body metrics change stat should be based on selected time frame 
  10. [x] Move goals and calorie target to the body tab settings 
- [x] **Profile Tab**
  1. [x] Add achievements card
  2. [x] Add subscription card
  3. [x] Put personal data into a card
  4. [x] Group other settings appropriately into cards
  5. [x] Add an app version label at the bottom
- [x] **Onboarding flow redesign** — current `AppSetupView` gets users into the app but likely doesn't sell the value. New flow:
  1. Hero screen: "Track every vitamin, mineral, and amino acid. Offline."
  2. Goal setting: what are you tracking for? (general health / specific deficiency / diet protocol)
  3. Profile setup (age, gender, weight → RDI, BMI calculation. Height -> useful for anything?)
  4. Notification permission
  5. Paywall (contextual, after they understand the value)
  6. Discount for quick subscribers (current subscription is advertised as a discount, available for the first 24 hours, countdown on dashboard, afterwards only the "full-priced" subscription is avaialable)
- [x] **Nutrition Tab Customization & Charts**
  1. [x] Ability to select and order which nutrients are on the nutrition tab (per nutrient on/off toggle, order within nutrient group)
  2. [x] Use Swift Charts for nutrient intake charts instead of my own
  3. [x] Add trend charts, and nutrient trend charts, to calories, macros, water (like other nutrients have, navigated to by clicking their tile)
  4. [x] Move nutrition goals from profile to nutrition tab settings (same button icon as body tab settings)
- [x] **Analytics:** Track onboarding funnel (step completion rate, drop-off point), time-to-first-log, and day-1/day-7/day-30 retention cohorts
- [x] **Export (CSV)** as a premium feature — export all logged foods with nutrient data for a date range. Useful for users tracking for medical or clinical reasons (a natural Nutrient Logger audience).
- [x] **Nutrient deficiency insights** — a simple weekly digest view: "You've been consistently low in Vitamin D and Magnesium this week. Here are foods that would help." This is premium-only and differentiates from every macro-focused competitor.
- [x] Address the `//TODO: Days with foods hang for a second while loading` in `DashboardView.swift`
- [x] **Misc**
  1. [x] Calorie goal ring on nutrition tab
  2. [x] Food search bar not immediately in view
  3. [x] Crash when searching "Five guys"
  4. [x] Match styling across app (text fields are sometimes black or blue, other inconsistencies?. Generally, interactive elements should be .accentColor, non-interactive text should be .black.) — colored the black-text editable TextFields to `.accentColor` (EditProfileView height, BodyMetricCustomizeSheet goals, NutritionSettingsSheet, WeightEntrySheet, ConsumedWaterView custom amount, EditMealView name); dropped EditMealView's stray `.roundedBorder` style; replaced BodyMetricCustomizeSheet's hardcoded `Color.black` (broke dark mode) with default `.primary`; replaced hardcoded `.blue` with semantic `.accentColor` in FoodSearchView and MarketingView
  5. [x] Fix food log field tapping area (way to small especially portion amount "1")
  6. [x] Search as you type
  7. [x] Check places where we show the marketing view. Do they properly block the premium feature (audited all `MarketingView` presentation sites — all gate correctly; removed dead `showMarketingView`/`fullScreenCover` code in `NutrientTrendView` that never fired since its only caller already blocks free users)
  8. [x] Dismiss keyboard on scroll in BodyMetricCustomizeSheet, NutritionSettingsSheet
  9. [x] Micronutrient goals button doesn't navigate
  10. [x] Profile image should be primary color so that it is black in light mode and white in dark mode
  11. [x] Have onboarding match light or dark mode instead of being dark all the time
  12. [x] Onboarding weight entry - dismiss keyboard on scroll
  13. [x] Onboarding paywall - add discount percentage off
  14. [x] ConsumedNutrientDetailView chart - Only show upper limit if the intake is close to or above the upper limit.
  15. [x] NutrientTrendView - Add upper limit to trend chart. Only show upper limit if the intake is close to or above the upper limit.
  16. [x] Log Food Screen - Put date, meal time, portion, portion amount in a card together like other screens with grouped fields

### App Store Connect
- [x] Consider adding a **third subscription tier**: an annual "Family" or one-time lifetime purchase if StoreKit 2 supports it — v4.0 is a natural moment to introduce this
- [x] Prepare **promotional pricing** for launch week (introductory offer on yearly plan)

### Store Listing
- [x] **Full screenshot refresh** — all new screens focusing on user outcomes (What's the best background color for this kind of app to catch the customer's eye while they are searching on the app store)
- [x] Update **app description** completely — the v4.0 feature set is now materially different from what shipped in v3.x
- [x] Write a **launch blog post or Reddit post** in r/nutrition, r/carnivore, r/keto explaining the v4.0 story — what changed and why. Indie dev narrative resonates in those communities.

---

## v4.1 — "Tighten Up" *(~5–7 weeks)*
**Theme:** A grab-bag release grouped into three like-kind batches: fix data/goal-display accuracy, reduce scroll/tap friction on the two food-listing screens, and a scoped UX-psychology pass on retention/conversion surfaces.

### Code

**Nutrient Accuracy & Upper-Limit Awareness**
- [x] **Fix Sodium always reading 0%** — `Sodium_RDIs.swift` sets `recommendedAmount: -Double.greatestFiniteMagnitude` for every life stage (sodium has no RDA, only an AI/upper-limit in the DRI tables), and every percentage calculation in the app guards with `recommendedAmount > 0`, so it silently computes 0% everywhere. Fix: set `recommendedAmount` to the standard AI value per life stage, same precedent as `Potassium_RDIs.swift` (also AI-only). The displayed percentage becomes "% of AI" for sodium specifically.
- [x] **Remove Fluoride from the nutrition dashboard** — confirmed showing up right after Zinc, always at 0%. Root cause is a data-coverage gap, not a bug: fluoride has 0 rows in `fdc_survey.db` and only 538 in `fdc_legacy.db` (vs. ~7,000+ for sodium), so almost no logged foods carry fluoride data. Rather than fix the underlying data (see Backlog: Food database coverage), just remove it from the visible dashboard list — too few foods have it to make the % meaningful. Fixed the root leak too: it was already excluded from `DashboardMineralsSection`'s curated whitelist, but the "More" fallback (`otherNutrientIds`) surfaced any group nutrient not explicitly blacklisted — now permanently excluded via `DashboardMineralsSection.permanentlyExcluded`.
- [x] **Exceeded-goal dashed bar styling** — extend `CalorieGoalRing`'s existing dashed-arc-past-100% visual language (solid arc to goal, translucent-fill + dashed-stroke arc for the overage) to:
  - Macro bars (`DashboardMacrosSection`'s `Macro()`, currently a native `ProgressView` capped with `min(amount/goal, 1.0)`) — solid bar to goal, dashed overage bar in the *same* per-macro color (carbs/fat/protein accent), since exceeding a macro goal isn't inherently bad.
  - Vitamin/mineral bars (`DashboardNutrientsSection`'s `CompactNutrientRow`, currently a Capsule gradient bar capped at 100%) — solid bar to goal (existing green/accent/orange/red threshold coloring), dashed overage bar in a warning color, triggered by crossing `upperLimit` (not just the RDA/goal) — reuse `LifeStageNutrientRdi.upperLimit`, same source the v4.0 trend/detail charts already read.
  - Add unit tests for the goal-vs-upper-limit threshold logic (when the dashed segment should appear).
  - Shipped as a shared `GoalProgressBar` view (`Views/GoalProgressBar.swift`) backed by pure layout math in `Scenes/Dashboard/Domain/GoalProgressBarLayout.swift` (11 unit tests), used by both `DashboardMacrosSection` and `DashboardNutrientsSection`.
- [x] **"High this week" card** — nutrients that exceeded their `upperLimit` on any day in the last 7 days. Qualification logic lives in `HighLimitCalculator.swift` (10 unit tests). Merged into a single combined **"This Week"** card together with the existing deficiency ("Low") signal — one `DashboardWeeklyNutrientWatchSection` (replacing the separate `DashboardDeficiencySection`/`DashboardHighLimitSection`) with labeled "Low"/"High" chip groups, since both are the same "things to watch this week" concept sharing the same 7-day window. Still premium-gated as a whole (locked teaser + `MarketingView`, unified `weeklyNutrientWatch` trigger), and still tapping a "High" nutrient navigates to its trend view (a "Low" nutrient still goes to its library detail view, unchanged). Added a guaranteed high-sodium day (extra soy sauce) to the App Store screenshot seed data so the "High" section always has something to show.

**Meal-Card Restructure**
- [x] **`ConsumedMealsView`: one card per meal** — collapsed each meal into a single `ConsumedMealCard` with an aggregated calorie/macro summary (`CircleChart` rings, same visual language as the per-food version) and foods listed as simple rows inside the card. Kept the delete-whole-meal action as the card header. Per-meal totals reuse the already-tested `NutrientDataAggregator` (fed the meal's fetched `FoodItem`s), so no new pure aggregation math needed dedicated tests.
- [x] **Add-food button per meal** — added to the bottom of each meal card, deep-linking to `FoodSearchView` pre-filled with that meal's date and time. Required threading new `initialDate`/`initialMealTime` params through `FoodSearchView` → `FoodDetailsView` (defaulting to today / `.forCurrentTime()`, unchanged for every other existing call site); logged-food edits still override via the existing `populateFieldsIfNeeded()`.
- [x] **`ConsumedNutrientDetailsView`: one card per meal** — same per-meal card treatment for "Contributing Foods", replacing per-food cards grouped under a plain meal-time label. `ConsumedNutrientDetailsFoodRow` gained a `wrapInCard` flag so it can render as a plain row nested inside the new meal card (unchanged/still self-carded for its other caller, `ConsumedWaterView`).
- [x] **Fix duplicate-foods bug** — root cause wasn't the `ConsumedNutrientDetailsView` ForEach itself (already keyed by array offset) but two upstream `Identifiable` conformances that were too coarse: `FoodItem.id` was hardcoded to `-1` for every food (fixed: now `fdcId`), and `NutrientFoodPair.id` was just `"nutrientNumber-fdcId"`, which collides for two separate real log entries of the same food (fixed: now also includes date/meal/portion/amount). Added a defensive dedup in `ConsumedNutrientDetailsView.mealFoods` against exact-value-duplicate `FoodItem`s as a second layer of protection.

**Behavioral Design** *(mostly copy/reorder, low code risk)*
- [x] **Goal gradient effect** — gave each "0% at day start" moment a small visual floor so it never renders as a totally blank/dead state (the actual numbers shown stay accurate — this is decorative only):
  - `CalorieGoalRing`: minimum 2% arc.
  - `WaterWaveCircle` (`ConsumedWaterView`): minimum 3% wave fill.
  - `StreakCardView`: no longer hides itself entirely at count 0 (was `if count > 0`) — now shows a dimmed flame + "Start a Day/Week Streak" invitation, with the mini milestone progress bar given the same minimum-fill treatment.
- [x] **Loss aversion** — `MarketingView` now shows a contextual "Don't miss out on X" headline (matching the existing "Don't break your streak!" notification framing) for paywall triggers tied to one specific locked feature (trend charts, Health sync, weight goals, micronutrient goals, CSV export, weekly nutrient watch); generic entry points (smart paywall, deep link, profile upsell) keep the neutral headline.
  - Correction to this doc: there is no lifetime/family tier in the code — the v4.0 "consider adding a third tier" checkbox was apparently decided against, not shipped. The "trial-ending copy" idea also has no existing surface (no trial-ending reminder flow exists) — scoped this item to the achievable part instead.
- [x] **Contrast effect** — re-scoped for the reason above: instead of anchoring against a lifetime/family tier, `MarketingView`'s yearly button is now the bold filled "primary" CTA with a monthly-equivalent price ("Just $X.XX/mo") next to its lump sum, while monthly is a plain outlined "secondary" button — the same $90-steak-next-to-a-$40-salmon anchor, applied to the two tiers that actually exist. (`OnboardingPaywallView` already had an equivalent "Best Value" treatment from v4.0; this brings the general in-app paywall up to the same standard.)
- [x] **Endowment / IKEA effect** — updated footer copy on `NutritionSettingsSheet` and `BodyMetricCustomizeSheet` ("build your Nutrition/Body tab exactly the way you want it") and `CustomFoodsLibraryView`'s title/empty-state ("My Custom Foods", "saved to your own personal library").
- Deliberately **not** doing this pass: reciprocity (already covered by the 7-day trial + first-24-hours discount from v4.0) and smart defaults / less friction (already substantial — auto meal-time selection, search-as-you-type); revisit only if reviews flag specific friction points.

### App Store Connect
- No product changes needed

### Store Listing
- Update **What's New**: "Fixed sodium tracking, upper-limit warnings, and a cleaner meal-by-meal view of your day"

---

## v4.2 — "Tighten Up a Bit More"

### Code

- [x] Redesign onboarding
- [x] Add Open Food Facts attribution
- [x] Out of proportion nutrients (electrolytes, others?) — "Nutrient Balances" on the weekly watch card, customizable + user-defined ratios
- [x] Too high nutrients should be averaged like too low
- [x] Remove ads. Replace with "go premium" style CTAs, tailored to the specific situation in which they are shown if applicable.

---

## v4.3 — "Onboarding personalization and value showcase"
**Theme:** Make the app *demonstrate* its micronutrient value during onboarding instead of just asserting it, and personalize that value to the user so the payoff feels like it's about them. The paywall should never be the first payoff.

**Design principle — diet presets promote *gap* nutrients:** each diet/concern answer surfaces the nutrients that are *hard to maintain* on that diet (plant-based → B12/iron/zinc, keto → electrolytes, carnivore → Vitamin C/folate/manganese), not the ones it's already rich in. It's expected — and desirable — that a promoted "gap" nutrient reads near 0% at first; that low number *is* the value demonstration. Keep this rule when adding future presets or a diet "mode."

### Code

- [x] **Add personalization to onboarding** — new step 2 of 4 (hero → personalization → notification → paywall). Two menu questions (diet + main focus), both defaulting to a neutral option, each with a live reflect-back line. On continue: unions the two answers' promoted nutrients per group, reorders them to the top of the Nutrition tab, raises each affected group's visible count to `max(3, promotedCount)` so nothing hides under "More", stores both answers on `User`, and logs `onboarding_personalization_selected`. Groups the user already customized are never clobbered. Visible count is also adjustable afterward via a per-group stepper in Nutrition Settings.
  - Domain: `CustomizableNutrientGroup`, `NutritionDietPreset`, `NutritionConcern`, `NutritionPersonalizationPlan` (pure, unit-tested), `NutritionPersonalizationApplier` (unit-tested).
- [x] **Add demo dashboard to onboarding** — a pre-populated sample day shown after personalization (before the paywall) so the user sees the end-state they're working toward.
  - Seed a realistic day of foods **matching the selected diet** — carnivore → steak/eggs, not a kale smoothie; vegan → tofu/oats/lentils; keto → salmon/avocado; pescatarian → fish; balanced → a mixed day. Reuse the existing `ScreenshotDataSeeder`/`RemoteDatabaseForScreenshots` seeding pattern.
  - Reuse the real dashboard section views (`DashboardNutrientsSection`, calorie ring, macro bars) with a mock aggregator so it looks exactly like the live app, not a bespoke mockup.
  - Highlight the **promoted gap nutrients** the personalization step just chose — a couple rendered low/red — so the "aha" lands: "this is what logging will show you."
  - Keep it read-only (or a single "log your first food" CTA that deep-links into search); don't build a second interactive dashboard.
- [x] **Let existing/returning users personalize too** — a "Personalize → Diet & Focus" entry point at the top of Nutrition Settings pushes `NutritionPersonalizationSettingsView`, which loads the persisted `User.dietPreset` / `User.nutritionConcern`, shows both pickers with live reflect-back lines, and re-applies the ordering. Non-clobbering apply by default (fills only groups the user hasn't hand-arranged); when a custom arrangement exists it also offers an explicit "Reset to Suggested Order" (confirmed) that re-sorts every promoted group. Reuses `NutritionPersonalizationApplier`; logs `settings_personalization_updated`.
- [x] **Pick-a-food instant breakdown** (Nov 7 2026) — new step between personalization and the demo day: tap one of four diet-fitting foods to see how many nutrients one serving reports, what it's richest in, and which of the diet's gaps it barely touches. Logs `onboarding_food_breakdown_viewed` (diet only, no food name). Compare the demo-step reach before and after to see whether the extra step costs completions.
- [ ] **(Consider) additional value-showcase moments** — evaluate against the demo dashboard; ship whichever tests best, don't stack all of them:
  - *Pick-a-food instant breakdown* — one tap on a familiar food reveals a breakdown 10× richer than macro-only apps. Strongest standalone "aha" from the brainstorm; could replace or precede the demo dashboard.
  - *Contrast screen* — "Most trackers show 4 numbers. We show 30+." A static side-by-side; cheap, no personalization needed.

### App Store Connect
- No product changes needed.

### Store Listing
- New onboarding screenshots (personalization step + diet-relevant demo dashboard).
- **What's New:** "New: a personalized setup that tunes your dashboard to your diet and goals from day one."

### Analytics
- Extend the onboarding funnel: personalization step completion, diet/concern selection distribution, demo-dashboard viewed, and drop-off between personalization → demo → paywall. Feeds the backlog "onboarding funnel tracking on Google Analytics" item.

---

## v4.5 — "First Session"
**Theme:** The 90-day plan (Nov 2026): fix the first session, show the payoff early, speak to carnivore, keto and paleo eaters, and stop underpricing.

### Release checklist
All code is on `dev` (pushed through 86d0982). App Store Connect has 4.4 live and no 4.5 version yet. The newest build, 72 from Nov 5, predates the v4.5 work.

**Before building**
- [x] Create the GA4 custom definitions in `docs/ONBOARDING_FUNNEL.md` (step 1). They only collect from the day they exist, so do this before release or launch week's funnel is lost.
- [x] Merge `dev` into `main`, if releases ship from `main`.

**Build**
- [x] Build 4.5 from the latest commit (Xcode Cloud, or Archive → Distribute in Xcode) and wait for it to finish processing.
- [x] TestFlight check on a phone: Replay Onboarding (Debug only, so on TestFlight delete and reinstall), log a food, scan a barcode, add a custom food.

**App Store Connect: version 4.5**
- [x] Create iOS version 4.5 and attach the build.
- [x] English: paste What's New (v4.5) from `AppStoreListing.md`. Compare the description, promotional text and keywords with the doc, too.
- [x] Other 10 languages: paste What's New (v4.5) and the new promotional text from each localized doc (translated Nov 9 2026). Search examples like "bbq" and "cold brew" stay in English, since the food database is English.
- [ ] Screenshots: caption 4 is now "Your Food Log Never Leaves Your Phone" (translated in each localized doc). Update it in the `.mockup` files, re-export every language and upload. Do it with 4.8's new screenshot set (v4.8 → Store Listing).
- [x] iPhone Duo screenshots: optional until April 2027. Raw captures are in `docs/store-screenshots/v4.5-duo/`.
- [x] App Privacy: add **Search History** (used for Analytics, not linked to the user, not used for tracking), and **Health & Fitness** if you count the diet answer as that. Remove any advertising data types left over from AdMob, since the app has no ad SDK now.
- [x] App Information → Privacy Policy URL: make sure it points to a real policy. The website footer's "Privacy Policy" link goes to Apple's standard terms of use.
- [x] Release option (manual or automatic after approval), then Submit for Review. Submitted Nov 9 2026, approved Nov 11 2026.

**After approval**
- [x] Raise prices (below). They're independent of the release, so this can happen any time.
- [x] ~~Start the gap-first product page test~~ Dropped Dec 11 2026 for too little traffic. The default page goes gap-first with 4.8 instead (v4.8 → Store Listing).
- [x] Deploy the website so the new "food log" wording goes live, with a privacy policy page at https://nutrientlogger.com/privacy/ (live Nov 11 2026).
- [ ] Set https://nutrientlogger.com/privacy/ as the Privacy Policy URL in App Store Connect (App Information), if it isn't already.
- [ ] A week in: check the onboarding funnel. `food_breakdown` → `demo` should be near 100%.

### App Store Connect
- [x] **Raise prices** (pricing check, Nov 6 2026). Raised Nov 9 2026. Full prices sit below every comparable tracker (Carb Manager ~$40/yr, Cronometer Gold ~$50–60/yr, MacroFactor ~$72/yr, MyFitnessPal and Lose It ~$80/yr). The 24-hour launch price is what nearly everyone pays, and because the launch prices are separate products they renew at that price for good.
  - [x] Launch yearly (`nutrient.logger.premium.yearly`): $9.99 → $19.99
  - [x] Launch monthly (`nutrient.logger.premium.monthly`): $1.99 → $3.99
  - [x] Full yearly (`nutrient.logger.premium.yearly.full.price`): $29.99 → $39.99
  - [x] Full monthly (`nutrient.logger.premium.monthly.full.price`): $5.99 → $7.99
  - [x] Choose "keep current price for existing subscribers" on each change
  - [ ] Changed Nov 9 2026. Around Jan 8 2027, compare the following 60 days of proceeds per download with the 60 days before. Too few purchases (~5/month) for an A/B test.
  - No code change needed: paywalls read prices from StoreKit and compute the "% off" labels.
- [x] ~~Run the gap-first screenshot test with product page optimization~~ Dropped Dec 11 2026; see App Store Connect: January.


---

## v4.6 — "First Week"
**Theme:** Day-1 retention is the 90-day plan's red flag (about 2.7% come back the next day). Get new users to their first full logged day, where the gaps recap is, and give the diet-guide audience a way in.

### Code
- [x] **First-day reminders** (Nov 11 2026): for a user's first 7 days after onboarding, until their first full day (breakfast, lunch and dinner), the evening reminder fires whenever today isn't full, not only when nothing was logged since noon, and names what's missing: "One meal to go: Log dinner to see which vitamins and minerals your carnivore day is short on." Everyone else gets the usual reminder. Measure with `first_full_day_logged` (share of new users who reach it, and `day_number`), before vs. after.
- [x] **Delightful interactions** (Nov 17 2026): a success haptic when a food is logged and a bounce on the "logged" checkmark; the first-day recap reveals its gaps one by one with bars filling; a weekly gap that closes turns green with a checkmark before leaving the card; a repeated meal fills in food by food; water taps per glass and splashes at the goal; a nutrient row flashes green when a log reaches its goal; a "Premium unlocked" card after any purchase; streak haptics, shown when the user is back on the dashboard; selection haptics on every pill row and the day arrows. Bigger animations turn off with Reduce Motion.
- [ ] **Carnivore Diet Guide promo** (Nov 11 2026, in that project, not yet committed): a Nutrient Logger card at the end of every article. Taps log `nutrient_logger_promo_tapped` there; downloads show in Nutrient Logger's App Analytics under Sources → App Referrer.

### Store Listing
- [x] **What's New (v4.6)** in `AppStoreListing.md` and all 10 localized docs (Nov 23 2026).
- [x] **Description trimmed to fit 4,000 characters** in every language: no per-feature Premium labels, Streaks / CSV Export / Learn as You Log removed, and one closing line naming the Premium features (guideline 2.3.2). The localized descriptions also caught up with English (carnivore/keto/paleo paragraph, paleo, batch cooking).
- [ ] Localized keywords still include "cronometer" and "myfitnesspal", which the English keywords dropped under guideline 2.3.7. Replacing them needs per-country keyword research.

### Release
- [x] Submitted for review Nov 23 2026 as **4.6 (78)**, built from `054f51e` (tag `v4.6(78)`), approved Nov 24 2026.

**After approval**
- [ ] A week or two in: compare the share of new users who log `first_full_day_logged` (and its `day_number`) with the weeks before 4.6. That's the first-day reminder's success measure.
- [ ] Try the new haptics on a phone from the App Store build; the Simulator can't play them.
- [ ] Carnivore Diet Guide promo card: still uncommitted in that project.

---

## v4.6.1 — Portion fix
**Theme:** Two fixes found while porting to Android. The Android 4.6 (101) on Google Play already has both.

### Code
- [x] **Legacy portion amounts** (Nov 23 2026, `2141d4d`): most SR Legacy portions store their amount as an integer, which was read as missing, so "4 oz = 113 g" was offered as "1 oz = 113 g" and a log counted several times the nutrients (2,740 portions across 2,653 foods). Past log entries keep the weights they were logged with. When a remembered portion now weighs something else, the current one is selected.
- [x] **CSV "Total Grams"** (Nov 23 2026, `2b18dae`): the grams column was one portion unit's weight. It's now the weight eaten (amount × unit weight), like the nutrient columns.

### Store Listing
- [x] **What's New (v4.6.1)** in `AppStoreListing.md` and all 10 localized docs (Nov 27 2026). The CSV column names and "Export Data" stay in English, as in the app.

### Release
- [ ] Archive 4.6.1 with Xcode Cloud, tag it `v4.6.1(build)`, and submit it with the What's New text in all 11 languages.

---

## v4.7 — "Done for Today"
**Theme:** The first of three releases planned from the Dec 4 2026 brainstorm. The first-day recap is where the app pays off, and only 5 of 60 new installs reached it between Nov 12 and Dec 2. A "full day" means breakfast, lunch and dinner, which many of the carnivore and keto eaters the listing targets never log. Fix that rule, ask for ratings while people are still around, and have the store ready for January: New Year's resolutions, World Carnivore Month and Veganuary. Aim to submit around Dec 14 so it's live before the holidays.

### Code
Already on `main`, none of it tried on a phone yet:
- [x] **Recent water amounts** (Dec 1 2026; iOS `e6abaa8`, Android `1525046`): a second Quick Log row on the water screen with the last three amounts typed.
- [x] **The paywall survives a failed plan load** (Dec 3 2026; iOS `cc4b97b`): loading always ends, Restore and Skip always show, and both paywalls say "Plans couldn't load" with Try Again. Before, a failed load hid "Skip for Now" and trapped a new user on the onboarding paywall.
- [x] **Log saved meals by weight** (Dec 3 2026; iOS `426eed2`, Android `73406c3`): Log Meal takes servings or grams. The gram total is the raw ingredient weight.

New on Dec 4 2026 (the Android ports are from Dec 5), in both apps, none of it tried on a phone yet:
- [x] **Meals per day** (iOS `f9e6925`, Android `70acff0`). `FullLoggingDay` gates the first-day recap (`FirstDayRecapTrigger`), the rating prompt (`ReviewRequestTrigger`), the monthly paywall (`AutoMarketingPromptTrigger`), the morning gap tip (`GapTip`), the first-week reminder (`FirstDayReminder`) and the `first_full_day_logged` event. It meant breakfast, lunch and dinner, so someone who eats once or twice a day got none of them.
  - "How many meals a day?" (1, 2, 3 or more) is the second question on the onboarding personalization step, and "Meals a day" sits under Nutrition Settings → Diet & Focus, saved as soon as it's picked. The Diet & Focus row's description says it's there (iOS `92cb50f`, Android `1b704ac`). Stored on `User`, default 3, so nothing changes for existing users.
  - With 1 or 2, a day is full once that many meal times have food, snacks included: `MealTime.forCurrentTime` files a 3 pm meal under Afternoon Snack. With 3, the rule stays breakfast, lunch and dinner.
  - `FirstDayReminder.message` has wording for one and two meals ("Log today's meal to see…", "Log your second meal to see…").
  - New event `meals_per_day_selected` (`meals_per_day`, `source` = `onboarding` or `settings`) and user property `meals_per_day`; register both as custom definitions in GA4 (see `ONBOARDING_FUNNEL.md`). The privacy policy lists the answer among what analytics carry (iOS `1cc9ed9`, Android `e1d1b15`).
  - Side effect: "What matters most to you?" is now the third question and starts below the fold on an iPhone 17 Pro. The continue button reads all three answers back.
  - On Android that read-back was wider than the button at larger font sizes: on a 360 dp phone at 1.15x, "Keto / Low-carb · 3+ meals · Muscle / athletic" lost its last word. The button's second line now shrinks to fit, down to 70%, on every screen that uses it (Android `55622a6`). Measured in a layout test, not on a phone: whole through 1.5x on 360 dp, an ellipsis on some combinations beyond that.
- [x] **"Done for today?" card** (iOS `cfddcf8`, Android `3080d82`). On today's Nutrition tab once something is logged, until the first-day recap has been shown: "Done for today? See what it was short on." It opens the recap whatever the meal count, for the day that doesn't match the usual pattern, and is hidden on a day that's already full, since that recap opens by itself. A day finished this way counts as the first full day (`first_full_day_logged` has `completed_by`: `meals` or `done_button`), ends the first-week reminder, and gets the next morning's nutrient tip.
- [x] **Ask for the rating sooner** (iOS `80462cf`, Android `e7e3fbd`). `ReviewRequestTrigger` wanted a 7-day streak on a full day. With day-1 retention near 3% almost nobody got there; the last written App Store review is from Sep 22 2026. It now asks on a full day once food has been logged on 3 days, consecutive or not, and never in a visit that showed the first-day recap or a paywall (a visit ends when the app goes to the background). The 120 days between asks and the opt-out are unchanged. `review_requested` gained `logged_days`. Existing users with three logged days are asked on their next full day. Two things Android adds, because its monthly paywall and rating request wait for the user to be back on the Nutrition tab: the paywall counts for the visit from the moment it comes due, and a request is checked again just before Google Play is asked, and taken back if the recap or a paywall got in first.
- [x] **Duplicate a saved meal** (iOS `2bfb131`, Android `15d8e68`). A reviewer asked for it on Aug 26 2026. My Meals offers Duplicate on each meal and the meal editor has a Duplicate button; either opens a copy in the editor as "<name> copy" (then "<name> copy 2"), saved only when the user saves it. From the editor the copy starts from what's on screen, unsaved edits included. On iOS it's a swipe and a touch-and-hold menu on the row; on Android each row has a menu with Duplicate and Delete.
  - **It froze on iOS** (reported Dec 5 2026; fixed in `f432f65`). Every copy hung the app until it was force-closed, from My Meals and from the editor's Duplicate button. The editor filled in the copy's name and foods as it appeared, and the screen's animation on its foods turned that into an animated change of the navigation bar's title while the push was still running; the bar and the list then never finished laying out. The editor is now handed its name, servings and foods when it's built. Checked on a simulator by starting the copy from code, both ways in: before, 99% CPU with the copy half drawn; after, the copy with its title, its foods and "Save Meal". Not tried by hand yet. The unit tests passed while the app hung, so they say nothing about it. It was reported on iOS only; Android's editor is separate code and wasn't changed.
- [x] **January challenge card** (Dec 5 2026; iOS `ef7c818` with six fixes and two more tests after it, through `87ce687`; Android `a5103a9`; the In-App Event below needs it). A card on today's Nutrition tab, under the streak card, counts full days toward 7: "Your carnivore week", "Day 3 of 7", a progress bar, and what today still needs by the meals-a-day rule ("Log both of today's meals to finish day 3. After day 7 you'll see what your week ran short on."). It's named for the diet picked in onboarding, and "Your January week" for a balanced diet or none. The days needn't be in a row.
  - **Day 7 gives one free look at the Weekly Nutrient Watch** for those seven days, not the trailing week, whatever window is set. The card becomes "Your carnivore week is in. See what it ran short on." and opens the watch card unlocked, headed "Your 7 Days". Opening it uses it up: it can be reopened for the rest of that day, in case it was closed by accident, and then the card is gone. Subscribers get the card too. Everyone else also sees a line saying the look is Premium's, free this once, and a "See Premium" button (paywall trigger `january_challenge`, headline "Don't miss out on what next week runs short on"). In the look a nutrient's chip doesn't open its trend chart: trends stay Premium, and they'd show the days up to today, not these seven. A balance still opens the foods behind it.
  - **Dates.** It can be started on any day from Jan 1 to Jan 31, so full days count through Feb 6, and a finished look can be opened through Feb 13. The first plan was Jan 1 to Jan 31 flat, which gave someone starting in the last week no way to finish. The card goes once seven days can no longer be reached. On iOS it's left out of App Store screenshots, and it's off where the phone's calendar has no January (Persian, Hebrew and the like), because the app's dates follow the device calendar; Android's dates are always ISO.
  - New events `january_challenge_day` (`day`, 1 to 7, each sent once a year, so they add up to a funnel) and `january_challenge_look_opened` (`is_subscribed`, sent the first time the look opens). Register `day` as a custom definition in GA4; the `diet` user property already splits both. Neither has been seen arriving in Firebase yet. An iOS debug build sends nothing (it uses the mock analytics engine). An Android debug build does send, as the app `com.jasonsapps.nutrientlogger.debug`, so days filled in with the preview below are reported from it.
  - An independent review of the first iOS commit found four defects, fixed the same day: the look handed out trend charts (`9ae3c32`), day 7's event could be skipped when the seventh day filled in without today's food changing (`7cd3f93`), a card left on screen past midnight could reopen a used look (`2467160`), and the debug preview couldn't reach day 7 before the 7th of a month (`0261c14`). The look could also show "All nutrients on track" for a moment before its figures were in (`5a6b6cc`).
  - **Android** has the same rule, wording, events and paywall trigger, compared with iOS file by file. It differs in presentation only: the look is a full-height bottom sheet with a Done button, and the finished card has no chevron.
  - **Checked** by unit tests (483 pass on iOS; 1,510 on Android, where lint has no errors and still 20 warnings, none in the new code) and, on iOS, by simulator screenshots: the card through the normal launch path, and the look through temporary launch hooks that weren't committed. The Android card hasn't been run on a device or emulator, and nothing has been tried by hand on a phone in either app.
  - To try it before January, in a debug build: on iOS, Profile → hold the version label → Debug Menu → Preview January Challenge runs the card now, counting full days from the start of last month so that seven can be filled in on any day, and Reset January Challenge brings back a look that's been used. On Android the same two are in the Profile tab's Debug section, as a switch and a row. The preview can't show what happens after the month ends (no new starts, the last week, the look's extra week); the unit tests cover those.
- [ ] **The Nutrition tab stays on the day it was left on** (noticed Dec 5 2026 while building the card, from the code; not changed and not tried on a phone; both apps). Neither app moves the selected day when the date changes: iOS keeps it in the view's state, Android in the screen's saved state. So an app left open overnight can come back on "Yesterday", and what belongs to today (the January challenge card, "Done for today?") isn't shown until the forward arrow is tapped. A fresh launch starts on today. Decide whether coming back on a new day should move the tab to today when it was showing the old today.

### Store Listing
- [x] **What's New (v4.7)** in `AppStoreListing.md` and the 10 localized docs (Dec 4 2026, `b3fa2b3`): meals per day, "Done for today?", saved meals by weight, duplicate meal, recent water amounts, and the paywall fix. "Diet & Focus", "Nutrition Settings" and "Done for today?" stay in English, as in the app. Google Play allows 500 characters per language, so the Play notes need a shorter cut.
  - [ ] It doesn't mention the January challenge. A line would tell the people who already have the app; it needs writing in all 11 languages before the submission.
- [ ] **Keywords:** paste the US field reworked on Dec 3 (`c375fe9`) with the submission. Recheck in Astro a few weeks after 4.7 is live.
- [x] **Say what Apple Health sync really writes** (Dec 4 2026, `a71028e`). The description listed "calories, protein, fat, carbs, and water". `HealthKitManager.nutrientMappings` has 39 entries: those five, the fat types, cholesterol, fiber, sugar, caffeine, 13 vitamins and 14 minerals. Five of them (biotin, iodine, chromium, molybdenum, chloride) have no values in either bundled USDA database, so the honest claim is "more than 20 vitamins and minerals"; 22 have data. All 11 descriptions and the website's home page now say so; "protein, fat, carbs" became "macros" where the 4,000-character limit was close (US is at 3,973). The privacy policy, in the app and on the website, lists everything Health sync writes and reads (`057f063`).
  - [ ] Before pasting the description: check on a phone that Health shows magnesium after a log.
  - [ ] The caption under screenshot 8, "Syncs automatically with Apple Health", could name the vitamins and minerals too; change it at the next re-export.
  - [ ] Check what the Android app writes to Health Connect before touching the Play listing. Its in-app privacy policy already names vitamins and minerals.
- [x] **The website no longer says the free version has ads** (Dec 5 2026, `122015e`; the old landing page in `docs/index.html`, `18302fc`). The home page's "No intrusive ads" block said the free version includes small ads and that Premium removes them. Ads left the app in v4.2. The blog's "no ads" lines are true and stay.
  - [ ] Three drafts still describe the app with ads: `APPLE_FEATURING_NOMINATION.md` ("Free with native ads"), `HN_LAUNCH_POST.md` ("free with small native ads", and a prepared answer that says the app uses AdMob) and `APP_STRATEGY.md`, which is the old plan. Fix the first two before either is sent.

### App Store Connect: January
The rules below were checked against Apple's In-App Events and product page optimization pages on Dec 4 2026.
- [x] ~~**Start the gap-first screenshot test**~~ Dropped Dec 11 2026: too little traffic for a test to call a winner. The default page goes gap-first with 4.8 instead (v4.8 → Store Listing).
  - Since Nov 12 the default page gets about 60 impressions and 2 downloads a day (about 3.5% conversion). Split 50/50, a month with January's usual bump could only reliably call a lift of about +50%, and Apple's 90-day maximum about +33%. Screenshot changes usually move conversion far less.
  - Tests only count the default page's traffic, and the four custom product pages now take part of the search traffic.
  - A test also keeps the default screenshots fixed while it runs: 90 days from January would block 4.8's new set.
  - Reconsider once the default page gets 500 or more impressions a day, enough to call a 10-20% difference.
- [x] **In-App Event for January**, the "First In-App Event" in `MARKETING_ROADMAP.md`. Found set up and approved on Dec 12 2026: "Carnivore Month Nutrient Check" (promoted from Dec 18, Jan 1–31, high priority) and "Carnivore Halfway Review" (promoted from Jan 1, Jan 15–31), both opening `nutrientlogger://dashboard`. The drafts below weren't used. An event can run up to 31 days and be promoted up to 14 days before it starts, and it's reviewed without a new app version. Apple rules out "general promotions that raise awareness about your app", hence the challenge card above.
  - Jan 1–31 2027, badge Challenge, deep link `nutrientlogger://log` (a custom URL is accepted).
  - Draft name, 30 characters at most: "7-Day Carnivore Gap Check" (25). "World Carnivore Month" (21) also fits, if the community's name for January should be on it.
  - Draft short description, 50 at most: "Log 7 days and see what your diet runs short on" (47).
  - Draft long description, 120 at most: "Log your meals for 7 days in January. Nutrient Logger names the vitamins and minerals your diet is short on." (108)
  - Art: a 16:9 card image (1920 × 1080 or larger) and a 9:16 detail image (1080 × 1920 or larger).
  - Submit it the week of Dec 14 so it can be promoted from Dec 18.
  - A second event with plant-based wording for Veganuary can reuse the same card; up to 10 events can be published at once.
  - [x] **Plant-based event** (Dec 12 2026): "Plant-Based Nutrient Check" (id 6846630177) with the carnivore event's dates, normal priority. Short: "Log plant-based meals and find your nutrient gaps." (50). Long: "Log what you eat plant-based this January and see which vitamins and minerals run short, like B12, iron and zinc." (113). Art cropped from okeykat's Unsplash photo `g4lw-MLwg7g` (Unsplash License), files in the top folder's `in-app-events/plant-based-jan-2027/`. "Veganuary" is a trademark, so it's only in the reference name. Submitted for review on its own Dec 12.

### Release
- [ ] Try the three merged features on a phone: recent water amounts, a saved meal logged in grams, and the paywall when plans fail to load (airplane mode on a fresh install).
- [ ] Try the Dec 4 features on a phone: the meals question in onboarding and under Diet & Focus, a one-meal day opening the recap, "Done for today?" on a partly logged day, the rating prompt on a third logged day (a TestFlight build never shows it; a debug build does), and Duplicate from My Meals and from the meal editor.
  - On Android as well: the onboarding button's read-back at the largest font size, and whether Google Play's rating dialog or purchase sheet ends the visit the rating rule counts (it assumes they don't send the app to the background).
- [ ] Try the Dec 5 work on a phone. Duplicate on iOS after the freeze fix: the swipe and the touch-and-hold menu in My Meals (Profile → Saved Meals), and the button in the meal editor. The January challenge card with the debug preview, in both apps: the count going up as days fill, the look on day 7 with and without Premium, and the card gone the day after the look was opened. The Android card hasn't been run at all yet.
- [ ] Archive 4.7 with Xcode Cloud, tag it `v4.7(build)`, and submit it with What's New in all 11 languages. Android is already at versionName 4.7, versionCode 102.

**After approval**
- [ ] Two weeks in: the share of new installs that log `first_full_day_logged` against the 5 of 60 from Nov 12 to Dec 2, the split between `meals` and `done_button`, the meals-per-day answers, and how often `review_requested` fires.

---

## v4.8 — "Your Usual Day"
**Theme:** Show a new user their own gaps before they've logged anything, and make a repeat day a few taps. People on restrictive diets eat the same things most days, and many take supplements the app can't see. Since Dec 12 2026 it also carries what was 4.8.1: an Apple Watch app (log water and usual meals from the wrist, complications for macros and nutrients), iPhone widgets that reset at midnight, and more control over the Body charts. Target: late January 2027, now later with the watch folded in; if it would push 4.9's public launch, 4.9 goes first. The 90-day plan's day-90 check is Feb 2.

### Code (both apps)
- [ ] **Usual-day builder in onboarding.** *iOS built Dec 11-12 2026 (36a56a8); Android ported Dec 12 2026 (20580f9, 0614b9b) and run on the emulator the same day; its fixes (a 0% gap left out of the result, the button over the search field) are in Android 656547a and iOS 733201b.** It takes the place of the sample demo day (`OnboardingDemoDashboardView`), and probably of the pick-a-food step too, so onboarding gets no longer: the hero step already loses 29% of the people who start.
  - After diet and focus: "Tap what you eat on a normal day." A grid of everyday foods at normal servings from the 77 in `GapFoods`, already filtered by diet (`allowedKinds(for:)`), with search for anything missing.
  - Then their own report, drawn with the real dashboard sections the way the demo day is now: "A day like this runs short on vitamin C, magnesium and folate", with the diet's usual gaps marked.
  - Building it logs nothing. The picks are kept as the user's usuals.
  - Analytics: `onboarding_usual_day_built` with the number of foods and of gaps shown, no food names, the same rule as `onboarding_food_breakdown_viewed`. Update `stepNames` in `OnboardingView` and the GA4 funnel exploration.
  - Tests: the gap list for a built day, and the diet filter.
- [ ] **Onboarding reordered around that result** *(iOS built Dec 11-12 2026, 36a56a8: personalization → usual_day → personal_result → premium_preview → paywall → notification; Android ported Dec 12 2026 (20580f9, 0614b9b), run on the emulator the same day)* (planned Dec 8 2026; clickable mockup at https://claude.ai/artifact/GGiwFLYCa3HTT6iFZcPuWH, source `onboarding-mockup.html` in the folder above the two repos). The aim is the fewest taps from install to "this could be worth paying for": about 6 taps to their own result and the paywall.
  1. Diet first, with its gap note. The hero step folds into it or goes.
  2. The usual-day grid above (the mockup says "yesterday"; pick one wording).
  3. Their own recap, labeled as an estimate from typical portions.
  4. A Premium preview built from that result: "Is vitamin D low every day, or just yesterday?", a week chart with their day real and the rest blurred, and one line on the Weekly Nutrient Watch.
  5. The paywall, its headline naming their gaps ("Close your vitamin D and calcium gaps"), "Not now" always visible.
  6. Notification permission last, its text tied to their gap ("Log dinner to see how your vitamin D did").
  - Analytics: add `onboarding_personal_result_shown` and compare installs → personal result → trial start against 4.7's funnel. Let 4.7 run about two weeks first for a baseline.
- [ ] **Usuals on the Nutrition tab.** *iOS built Dec 12 2026 (36a56a8): a list of their own in the user profile, not saved meals; Android ported Dec 12 2026 (20580f9, 0614b9b) and run on the emulator. "Custom amount" for any usual added Dec 12 at your request (iOS 3d9966c, Android f8b9da6).** A day with nothing logged offers the usuals as a checklist by meal: tick what you ate, change an amount, log. It sits beside "repeat yesterday's meal" (`MealRepeat`) and saved meals. Decide whether usuals are saved meals under another name or a list of their own. People who installed before 4.8 can build theirs from Nutrition Settings.
- [ ] **Supplements.** *iOS built Dec 12 2026 (5789670); Android ported Dec 12 2026 (20580f9, 0614b9b) and run on the emulator; "Save Supplement" fix in iOS 733201b, Android 656547a.** The CSV writes "Supplements" as the meal, the widget only reads daily totals, and Health sync sends totals, so none of them needed changes on iOS.
  - A supplement is a custom food marked as one, with nutrients per dose: vitamin D 50 µg, magnesium 400 mg, or an electrolyte mix's sodium, potassium and magnesium.
  - "My supplements" is the daily stack, logged with one tap from the Nutrition tab. It isn't logged automatically; the log should show what was taken.
  - Supplements get their own meal time, so they don't count as a meal for the full-day rule and show as their own card. A new `MealTime` case is a stored-data change on both platforms: check the migrations, the CSV export, the widget and Health sync.
  - Nutrient details tell food from supplements ("38% from food, 100% from supplements").
  - They count toward the first-day recap, the Weekly Nutrient Watch and upper limits like any other log. "High this week" is where a doubled-up supplement shows.
  - Tests: the full-day rule ignores the supplements meal time; totals include it.
- [x] **Plural amounts** *(Dec 12 2026: iOS 863512c, Android db1e511)*: "3 eggs", "2¼ cups", "2 softgels" wherever an amount shows. Only nouns on a known list change, so units, sizes and fish stay as they are ("6 oz", "3 large", "2 small cod"); checked against every portion name in the bundled databases.

### Code: Apple Watch (iOS)
Planned as 4.8.1 on Dec 11 2026 and folded into 4.8 on Dec 12 2026 at the user's request. iOS only; a Wear OS app isn't planned. *Built Dec 12 2026 and checked in the watch simulator (Apple Watch Series 12, watchOS 27.2): every screen with demo data. Not yet seen: complications on a real face, the phone and watch talking to each other, background refreshes and the midnight reset. Those need a real watch; see `v4.8-manual-checks.md` in the folder above the two repos.*
- [x] **Free:** the watch app and every complication are free, with no Premium on the watch (decided Dec 12 2026).
- [ ] **Two new targets** embedded in the iPhone app: `Nutrient Logger Watch` (watchOS 26, `com.jasonsapps.NutrientLogger.watchkitapp`) and its complications extension (`….watchkitapp.Complications`). They borrow `Domain/WatchApp/*`, `SimpleDate` and a few helpers through membership exceptions, and share today's numbers through the App Group `group.com.jasonsapps.NutrientLogger` on the watch.
- [ ] **The phone stays the only food log.** The USDA database stays on the phone; the watch sends requests and shows what the phone sends back, over WatchConnectivity, with no server and no iCloud.
  - Phone → watch (`WatchConnector`): today's calories, carbs, fat and protein, water with the phone's one-tap amounts, every vitamin and mineral on the Nutrition tab in the user's order with its target, the day's biggest gaps, and the usual meals (`WatchAppDay`). Sent after every log, edit and delete, when the app opens and at midnight; with a complication on the face it goes as a complication update while the budget lasts.
  - Watch → phone: "log 250 ml of water" or "log my usual lunch" (`WatchAppRequest`), with `sendMessage` when the phone is reachable and `transferUserInfo` otherwise. The phone logs it the way the phone's own screens do, remembers the last 100 request ids so a retry isn't logged twice, and sends the new day back. The watch shows the log at once and keeps it on top of the phone's numbers until the phone confirms it.
  - Tests: encoding and decoding, the day builder (goals, the user's order, hidden nutrients, gaps, usual meals), the request handler (water, a usual meal, a repeated id logged once), and the watch's merge of pending logs (`WatchAppTests.swift`).
- [ ] **Screens:** Today (the calories ring, carbs, fat and protein against their goals, water, "Lowest today", and every vitamin and mineral a tap away), Water (the phone's one-tap amounts), and Usual Meals (one row per meal, confirm, log). No food search on the watch. `-screenshots` loads a demo day; `-watchScreen water|meals|nutrients` opens a page for screenshots.
- [ ] **Complications and Smart Stack** (WidgetKit): Calories (circular, corner, rectangular with carbs, fat and protein, inline); Macro Rings, concentric rings for carbs, fat and protein (circular and corner, added at the user's request); one nutrient the user picks, its own setting per face with the diet's usual gaps listed first and the top one as the default; Water; and Lowest Nutrient (rectangular, inline). Each timeline resets to zero at midnight.
- [ ] Analytics: `watch_logged` with `kind` (water or usual_meal) and the food count, no food names, and a `watch_app_installed` user property. Register both as custom definitions in GA4.
- [x] **The iPhone widgets reset at midnight** *(built Dec 12 2026)*. They now take the summary from the entry's own day, or zeros, with a second timeline entry at the next midnight. `updateDailySummary()` keeps one summary per day, updated in place, and deletes earlier ones; water logging and deleting now call it too, and so does the day change. Tests: `DailySummaryTests`.

### Code: Body tab charts (both apps)
Added Dec 11 2026 at the user's request. Same behavior on iOS and Android. *Built Dec 12 2026 in both apps. Android checked on the emulator (range menu, custom range, panning, press and hold, Show Goal, the goal start and its progress line); iOS checked in the simulator with the range and goal start set by launch arguments. Pinch to zoom isn't checked on either: it needs two fingers.*
- [ ] **Scrubbing:** press and hold, then drag, to read the date and value under your finger, so a plain drag can pan. Android keeps tap to select.
- [ ] **Show goal toggle:** in each chart's menu, saved per metric (`bodyChart_<metric>_showGoal`). It hides the goal line and the path to it.
- [ ] **Ranges:** 1 week, 1 month, 3 and 6 months, 1 year, all time, since the goal started, and a custom first and last day, in a menu. The stored `bodyChartPeriod` still reads the old values; "12M" is a year now.
- [ ] **Panning and zooming:** the chart holds every reading; drag to move through time and pinch between a week and everything. The value axis fits what's in view. Picking a range snaps back.
- [ ] **Goal start date:** one date for all goals, beside the deadline in Body Settings (`bodyGoalStartDate`). The charts mark it, the range menu gets "Since Goal Start", and each chart with a goal says "Down 4.2 of 10 lbs since Nov 1 (42%)".
- [x] Tests: the range and window math and the goal-start progress (`BodyChartWindowTests` on iOS, `BodyChartWindowTest` in core:domain on Android), and the Body tab view model on Android.

### Store Listing
- [x] **What's New (v4.8)** and a description line for supplements, in all 11 languages. *What's New drafted in all 11 listing docs Dec 12 2026, with a version for Play under its 500-character limit; the supplements and usual-day lines are in the English 4.8 description draft. Lines for the watch, the Body charts and the widget fix added in all 11 the same day (Play's version, without the watch, is 445 characters).*
- [x] **Privacy copy for the watch:** "never leaves your iPhone" is now "never leaves your iPhone and Apple Watch" in the 4.8 description draft, and `PrivacyPolicyView` has a fourth item for the watch (Dec 12 2026). The website's privacy page got the same item 4 the day 4.8 went live (Dec 13 2026), and its summary now says the food log "never leaves your own devices". Android's copy stays as it is.
- [ ] **Apple Watch screenshots** (required for a watch app): raw captures in `docs/store-screenshots/v4.8/watch/` (Dec 12 2026); captions to approve, see `AppStoreListing.md` → Screenshots.
- [x] A watch line in `APPLE_FEATURING_NOMINATION.md` (Dec 12 2026), for use once 4.8 is live, along with the Siri/Shortcuts backlog item.
- [ ] Look up "supplement tracker" in Astro before spending keyword characters on it.
- [ ] **Description:** *(supplements and usual-day lines added Dec 12 2026, 3698/4000; translation waits for your review of the English)* the English rewrite is drafted (`AppStoreListing.md` → Description for v4.8, Dec 11 2026). Add the supplements line, translate it into the other 10 listing docs, and copy it to the Play listing with Health Connect in place of Apple Health.
- [ ] **Default screenshots lead with the diet gap** *(raw usual-day captures for five diets in `docs/store-screenshots/v4.8/`, Dec 12 2026; captions and framing still to do)*, as the custom product pages already do (Carnivore opens with "What Carnivore Leaves Out"). Start from the plan in `AppStoreListing.md` → Screenshots → "v4.8: lead with the diet gap"; the usual-day report is the natural first screenshot if it ships. Do the caption-4 re-export in the same pass, for all 11 languages.
  - No product page test (dropped Dec 11 2026; see App Store Connect: January). Judge it in App Analytics instead: compare the default page's conversion rate for a few weeks before and after 4.8, and against the four custom pages. Diet searchers convert better, so the custom pages are a rough guide, not a control.

### Measure
- Onboarding completion must not fall: 22 of 72 finished between Nov 12 and Dec 2.
- The share of new installs reaching `first_full_day_logged`, and day-1 retention against the 90-day plan's 20% target.
- How many people set up a supplement stack, and how often it's logged.
- The share of active users who log from the watch, and whether they log more full days than those who don't.
- **When to check** (planned Dec 12 2026; 4.8 went live in both stores on Dec 13). Scheduled tasks in the desktop app run each check and write a report to `analytics-checks/` in the top folder.
  - In GA4, filter by app version 4.8 rather than by date. The baseline is Nov 12–Dec 2: 72 starts, 22 completed (31%), 29% lost at the first screen, 39% at the paywall. 4.7 only ran about six days, so use its week for the paywall step alone.
  - About 3 people a day start onboarding on iOS. After four weeks only a change of roughly 13–15 points in completion stands out from noise.
  - [ ] **Dec 17:** the 4.8 events arrive from both apps (`onboarding_step_viewed` with `usual_day` and `personal_result`, `onboarding_usual_day_built`, `onboarding_personal_result_shown`) and Android vitals shows no new crashes. GA4 takes up to a day to process, hence two days after release.
  - [ ] **Dec 22:** leaks, not wins. `usual_day` → `personal_result` should be close to 100%; a big drop there is a bug or a confusing step, with time to fix it before January.
  - [ ] **Jan 12 2027:** the main read against the baseline: completion, the first-screen and paywall leaks, `first_full_day_logged`, and day-1 retention for installs up to about Jan 8.
  - [ ] **Feb 16 2027:** trial starts and subscriptions (too few to judge sooner), with App Store Connect's subscription numbers. About six weeks before 4.9.
  - The In-App Events (shown from Dec 18), the holidays and January's keener users change who arrives, so lean on step-to-step rates more than install → trial.

### Release
- [x] **Xcode Cloud and the two new targets** *(Dec 12 2026)*. Build 106, the first with the watch, archived but failed all three exports (development, ad hoc, App Store) on code signing. Both App IDs (`com.jasonsapps.NutrientLogger.watchkitapp` and `….watchkitapp.Complications`) are registered with App Groups → `group.com.jasonsapps.NutrientLogger`. After a local archive and App Store export with automatic signing (`-allowProvisioningUpdates`) on the same commit, a rebuild (build 107) signed, exported and went to TestFlight internal testing. No project changes were needed.
- [x] App Store Connect shows an Apple Watch section on the version page once a build with the watch app is attached: watch screenshots go there. *(Four uploaded Dec 12 2026: today, water, meals, nutrients.)*
- [x] **Submitted Dec 12 2026 and live Dec 13 2026** in both stores: iOS 4.8 (110), tag `v4.8(110)`, Ready for Sale; Android 4.8 (103), tag `v4.8(103)`, 100% rollout.

---

## v4.9 — "Say What You Ate"
**Theme:** Logging friction is the complaint in the genuine reviews since 2022. Answer it the way only an offline app can: describe a meal in words or photograph a label, and nothing leaves the phone. This is also the release to launch in public, with a lifetime unlock and the Android app as news. Target: late February 2027, ahead of National Nutrition Month in March. It could ship as 5.0: `MARKETING_ROADMAP.md` allows one launch per major version, and the Show HN and Product Hunt launches planned for v4.0 are still open there.

### Code (both apps)
- [ ] **Type or dictate a meal.** One field on the search screen: "3 eggs, 8 oz ribeye and a tablespoon of butter".
  - Split it into items, read each amount and unit, and match each food with the existing search ranking. Search already splits "bagel with cream cheese" into its parts; this adds amounts.
  - Show the result as a list to confirm, each row editable (food, portion, amount), then log it all to one meal.
  - Start with a rule-based parser: it runs on every phone and can be unit-tested. Where the phone has an on-device language model (Apple's Foundation Models framework on iOS 26 with Apple Intelligence, Gemini Nano through ML Kit on the Android phones that have it), use it for the messier sentences, behind the same confirmation list. Never a network call.
  - Dictation is the keyboard's microphone: no speech framework and no new permission.
  - Analytics: how many items were parsed, corrected and removed. Counts only, no text.
  - Tests: a table of amounts and units ("a", "half", "1/2", "8oz", "two"), splitting on commas, "and" and "with", and what happens to a food that isn't found.
- [ ] **Scan a nutrition label.** On-device text recognition (Vision on iOS, ML Kit's bundled recognizer on Android) reads a Nutrition Facts or Supplement Facts panel into the custom-food form, to check before saving.
  - Offer it where a barcode scan finds nothing, and on the custom-food form. Keep the barcode on the custom food (`CustomFood.barcode` exists) so the next scan finds it.
  - US labels first, then the EU's per-100 g tables: Germany is the top install market.
  - Tests: parse saved label text, including % Daily Value lines and "less than 1 g".
- [ ] **Lifetime unlock.** A one-time purchase beside the subscriptions: a non-consumable on the App Store, a one-time product on Google Play.
  - `SubscriptionManager.isSubscribed()` returns on the first entitlement it reads; with two kinds of product it has to look at all of them. The profile's subscription card needs a lifetime state (no renewal date), and both paywalls a third option.
  - Price still to decide, somewhere from $59.99 to $79.99 against $39.99 a year full and $19.99 at launch. The app has no server costs, so the only risk is taking sales from the yearly plan: compare proceeds per download before and after, as with the Jan 8 2027 price check.
  - The 7-day trial stays on the subscriptions.

### Launch
- [ ] **Settle the analytics answer first.** It's the open pre-flight item in `HN_LAUNCH_POST.md`, and neither app can turn Firebase Analytics off. Suggested: a "Share anonymous usage data" switch in Profile (`setAnalyticsCollectionEnabled`), named in the post.
- [ ] Rewrite `HN_LAUNCH_POST.md`, which is written for v4.0, around on-device logging, the lifetime price and Android, and finish its pre-flight list.
- [ ] Post to Show HN, Product Hunt, r/androidapps and r/iosapps, linking to the site or a custom product page instead of the raw store link.
- [ ] Email the Buttondown list.

### Store Listing
- [ ] **What's New**, the description and screenshots for typed logging and label scan, in all 11 languages. Like search, typed logging reads English food names only; say so in the other 10.

---

## Content: "A day in micronutrients" *(weekly through January)*
The format of "What a Carnivore Day Looks Like in Micronutrients" (Nov 6 2026): real days logged in the app, every vitamin and mineral from USDA data, and a swap or two that closes gaps. Each post also yields a chart image and a 30-second screen recording to post where a community's rules allow; `MARKETING_ROADMAP.md` still rules out link-dropping. Mondays, like the last three posts.

- [ ] Dec 28: a lion diet day (beef, salt, water), out before World Carnivore Month starts
- [ ] Jan 4: a vegan day, for Veganuary
- [ ] Jan 11: a keto day
- [ ] Jan 18: a one-meal-a-day day, which pairs with 4.7's meals-per-day setting
- [ ] Jan 25: a fast-food day
- [ ] Feb 1: Bryan Johnson's Blueprint, from his published protocol with a source for every food; it leans on supplements, which pairs with 4.8

---

## Backlog (v4.x and beyond)

These are worth tracking but don't have a clear version slot yet:

- **Analytics:** Build the onboarding funnel tracking on Google Analytics. App side done Nov 7 2026 (time per step, back taps, its own paywall trigger, completion details, diet and focus as user properties). GA4 custom definitions created Nov 9 2026.
- **Food database coverage** — evaluate supplementing or replacing the underlying food database to close common-food gaps surfaced in reviews (beyond the search-ranking fix in v3.9). Separate problem from matching/ranking: this is about what's *in* the database, not how it's found.
- **AI photo logging** — the market is moving here fast (PlateLens, Nutrola). Expensive to build well; consider a third-party API (LogMeal, Calorie Mama) rather than training your own model.
- **Carnivore/keto mode** — preset nutrient goals for specific diet protocols. Natural cross-sell with Carnivore Diet Guide & Recipes.
- **Meal planning** — suggest meals based on nutrient gaps. High development cost but high premium value.
- **Android** — only relevant if subscriber base grows to justify the port.
- **Nutrition AI Analysis** - Use AI to analyze average nutrition and give feedback on how it might affect their health
- **Small Nutrient Group Analysis** - For example, analyze electrolyte intake and warn if out-of-balance/too low/etc.
- **iPad app — new platform target, not an optimization.** The main app is currently `TARGETED_DEVICE_FAMILY = 1` (iPhone-only); it doesn't run on iPad at all today. v4.0 is the right time to introduce it properly:
  - Enable iPad in the device family / App ID capabilities
  - Build a proper iPad layout (e.g. `NavigationSplitView` / sidebar) rather than scaling the iPhone UI
  - Test all major flows (dashboard, search, logging, charts, settings) at iPad sizes
  - You have iPad users from the Advanced 1st Aid HD days; this is a genuine new-platform launch that can recapture them
- **Custom search bar** - Could it provide better UI/UX? Should it be put directly on the root view of the nutrition tab?
- **App Preview video** (30-second screen recording) — barcode scan → dashboard with nutrient breakdown is a compelling 30 seconds
- **Localization** — your EU install data (Germany #1, Netherlands, Sweden, Ireland) suggests German and Swedish localizations could meaningfully increase conversion in those markets. v4.0 is the right moment to invest.

**From the Dec 4 2026 brainstorm**, not scheduled. Its picks are v4.7–v4.9 above; its marketing ideas are in `MARKETING_ROADMAP.md`.

- **Copy a whole day** — log yesterday, or any earlier day, again in one tap. v4.8's usuals cover the normal day; this covers "same as Tuesday".
- **Payoff after each meal** — after a meal is logged, say what it moved: "this meal covered 62% of your B12 and none of your vitamin C". The first-day recap waits for a full day; this doesn't.
- **Siri, Shortcuts and Lock Screen widgets** — App Intents for "Log water" and "Log my usual breakfast", a Lock Screen widget for today's biggest gap, an interactive water widget. The app has no App Intents, and its widget comes in two Home Screen sizes only. Helps a featuring pitch.
- **"What should I eat tonight?"** — rank the user's own saved meals and frequent foods by how many of today's gaps they'd close. `GapFoods` does this for a fixed list of everyday foods.
- **Seed oil and electrolyte tiles** — linoleic acid as a share of calories, ingredient flags on a barcode scan (Open Food Facts returns ingredients), and sodium, potassium and magnesium together in one card for keto and carnivore.
- **Symptoms and lab results** — a five-second daily check-in (energy, digestion, sleep, cramps) and lab values (vitamin D, ferritin, B12) charted against intake. Include the lipid panel (LDL, HDL, triglycerides) and fasting glucose: cholesterol is what carnivore eaters ask about most, and Vore and Cronometer both chart it (Dec 11 2026 competitor research). For people using carnivore as an elimination diet, and for "is it working?"
- **Pregnancy and breastfeeding targets** — `LifeStageNutrientRdi` knows age and sex only. These users are highly motivated, and "never leaves your phone" matters most to them.
- **Free first weekly report** — unlock the Weekly Nutrient Watch for a new user's first week so it arrives with their own data, then lock it. The paywall sells trends before there's any data to show. Related: the open question of what day 7 of v4.7's January challenge gives.
- **Share card** — a picture of a day or a recap to post ("my carnivore day in vitamins and minerals"). Every share is an ad, and it makes the charts for the content series.

**From the Dec 11 2026 competitor research**, not scheduled. The research doc itself isn't in the repo; most of its other ideas were already built or planned.

- **Foods that close this gap on a nutrient's detail screen.** Tapping a low nutrient on the dashboard opens `ConsumedNutrientDetailsView`, which shows its info and trends but no foods. The first-day recap and the Weekly Nutrient Watch already suggest foods through `GapFoods`, filtered by diet, and the Nutrient Library has "Foods containing…". Show the top few for the user's diet when the nutrient is under target. Cronometer and the new micronutrient apps sell this as "what to eat next".
- **Fat-to-protein ratio for carnivore and keto.** Carnivore eaters track it daily, and Vore and most carnivore apps show it. Nutrient Balances can't, since its ratios only offer vitamins and minerals (`NutrientBalanceSettingsView.selectableIds`). One line in the macros section when the diet is carnivore or keto/low-carb, by grams, with calories as an option. Decide whether it's free.
- **Nutrient explanations that work offline.** "About <nutrient>" downloads and parses the NIH fact sheet each time (`NutrientExplanationLoader`, SwiftSoup, URLs in `NutrientNumberToPropsMap`), except the few in `StaticNutrientExplanations`. It fails with no connection, against "works offline", and breaks if NIH changes its page layout. Replace it with short bundled cards: what the nutrient does, signs of low intake, and the best sources for the user's diet, with a link to the NIH page. Answers the review asking what each nutrient does.
- **GLP-1 users as an audience** (research first). People on GLP-1 drugs eat much less, so micronutrient and protein gaps are a real concern, and that fits the app's positioning. MyFitnessPal added GLP-1 tracking. Possible pieces: a diet option that puts protein, B12, iron, calcium and vitamin D first, a custom product page and a "day in micronutrients" post. Check Apple's health-claim rules (guideline 1.4.1) before naming the drugs in the app or listing.

---

## ROI Summary

| Version | Est. Effort | Primary Revenue Impact |
|---------|-------------|------------------------|
| v3.6 | ~1 week | Immediate — price increase 5x on yearly plan |
| v3.7 | ~2 weeks | DAU increase → more trial starts |
| v3.8 | ~2–3 weeks | Defuses majority of 1-star reviews (custom food entry) → rating recovery + conversion |
| v3.9 | ~2 weeks | Logging retention (goal-setting) + search quality; groundwork for v3.11 |
| v3.10 | ~2 weeks | Install increase (new keyword surface) + logging retention |
| v3.11 | ~3 weeks | Subscription conversion (concrete premium features) |
| v4.0 | ~4–6 weeks | Lapsed user reactivation + press/feature opportunity |
| v4.1 | ~5–7 weeks | Data trust + upper-limit awareness + reduced logging friction + behavioral conversion tuning |
