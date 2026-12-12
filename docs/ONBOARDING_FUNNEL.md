# Onboarding Funnel

How to see where new users drop off between the first screen and the paywall, in Google Analytics (GA4, fed by Firebase).

## Steps

From 4.8 ("Your Usual Day"):

| Index | `step_name` | Screen |
| --- | --- | --- |
| 0 | `personalization` | A welcome ("Let's find what your day is missing"), then diet, meals per day and focus |
| 1 | `usual_day` | "Tap what you eat on a normal day": a meal picker over a grid of everyday foods, plus search |
| 2 | `personal_result` | "A day like this runs short on…", what running low can lead to, then the day on the dashboard |
| 3 | `premium_preview` | "Is vitamin D low every day, or just some days?" with the rest of the week locked |
| 4 | `paywall` | Trial offer, headed with the user's gaps |
| 5 | `notification` | Reminder permission, now last, with App Store reviews that turn by themselves |

Up to 4.7 the steps were `hero` (0), `personalization` (1), `food_breakdown` (2, added Nov 7 2026), `demo` (3), `notification` (4) and `paywall` (5). Before Nov 7 2026 there was no `food_breakdown`, so `demo` was index 2. Compare versions by `step_name`, not `step_index`.

## Events

- `onboarding_step_viewed` (`step_name`, `step_index`): a step came on screen.
- `onboarding_step_completed` (`step_name`, `step_index`, `seconds_on_step`): the user moved on from a step.
- `onboarding_step_back` (`step_name`, `step_index`): the user went back from this step.
- `onboarding_personalization_selected` (`diet`, `concern`)
- `meals_per_day_selected` (`meals_per_day` = 1, 2 or 3, `source` = `onboarding` or `settings`): the answer to "How many meals a day?" on the same step, or a change under Nutrition Settings → Diet & Focus (added in 4.7). 3 stands for "3 or more".
- `onboarding_usual_day_built` (`food_count`, `gap_count`, from 4.8): the usual day was finished. `gap_count` is how many vitamins and minerals it reached less than half the goal of. Which foods isn't logged, since the privacy policy keeps food names out of analytics.
- `onboarding_personal_result_shown` (`gap_count`, from 4.8): the result step came on screen. It logs again if the user comes back to it.
- `paywall_shown` and `paywall_dismissed` with `trigger` = `onboarding`. Before Nov 7 2026 the onboarding paywall logged `smart_paywall`, mixed in with the in-app one, and skipping it logged nothing.
- `onboarding_completed` (`total_seconds`, `diet`, `concern`, `subscribed` = 1 or 0). From 4.8 it fires after the reminder question, which comes after the paywall.
- `onboarding_food_breakdown_viewed` (`diet`) was logged by the 4.5–4.7 breakdown step and stopped in 4.8.

After onboarding, from 4.8:

- `usuals_logged` (`food_count`, `edited_count`): a meal was logged from its "Log your usual breakfast" checklist. `edited_count` is how many foods went in at a different amount than usual. Each food also logs `food_logged`.
- `usual_day_edited` (`food_count`): Nutrition Settings → Your Usual Day was changed; `food_count` is the new total. Most users who installed before 4.8 build their usuals here.
- `supplements_logged` (`supplement_count`): the daily supplement stack was logged from the Supplements card on the Nutrition tab. Each supplement also logs `food_logged`.
- `supplement_created`: a custom food was saved with "This is a supplement" on. Logged instead of `custom_food_created`; editing one still logs `custom_food_edited`.

User properties `diet` and `nutrition_focus` are set when the diet question is answered (and again from Nutrition Settings), so every later event, including trial starts and purchases, can be split by diet.

User property `meals_per_day` is set with them from 4.7. It decides what counts as a full day (one or two meal times with food, or breakfast, lunch and dinner for three), so split `first_full_day_logged` by it to see whether one- and two-meal users now reach their first full day. Users who were never asked have no value and are held to three meals.

## Setup in Firebase / GA4

1. **Custom definitions** (GA4 Admin → Custom definitions). All of these are registered as of Dec 11 2026:
    - Event-scoped dimensions: `step_name`, `trigger`, `diet`, `concern`, `meals_per_day` ("Meals per day event"), `source`, `completed_by` (on `first_full_day_logged`: `meals` or `done_button`, from 4.7), `gap_count` ("Gap count")
    - Event-scoped metrics: `seconds_on_step`, `total_seconds`, `food_count` ("Food count"), and from 4.8 `edited_count` (not registered yet)
    - User-scoped dimensions: `diet`, `nutrition_focus`, `meals_per_day` ("Meals per day user")
    - Data only fills in from when a definition is created.
2. **Funnels** (Explore → Funnel exploration), open funnel off:
    - "4.8 Onboarding Funnel": `onboarding_step_viewed` where `step_name` = `personalization`, then `usual_day`, `personal_result`, `premium_preview`, `paywall`, `notification`, then `onboarding_completed`. Broken down by platform.
    - "Onboarding Funnel" is kept as the record of the 4.5–4.7 steps.
    - Trial starts aren't a funnel step, since a step there would drop everyone who skips the paywall. Use a segment on `onboarding_completed` with `subscribed` = 1 instead.
3. **Time per step**: a free-form exploration with rows `step_name` and the value average `seconds_on_step`, filtered to `onboarding_step_completed`.

## What to look for

- The biggest drop between two steps is the next thing to fix.
- `usual_day` is the only step that asks for work. If it loses many more people than the 4.7 `hero` step did (about a third), make the grid quicker before anything else.
- Split `onboarding_usual_day_built` by `gap_count`: if days with no gaps finish the paywall less often, the result needs something else to show them.
- The 4.7 baseline (Nov 12–Dec 2 2026): 78 started, 24 finished. The hero lost 29.5% and the paywall 38.5%.
- A step with many `onboarding_step_back` events is confusing people.
