---
title: "Should You Weigh Food Raw or Cooked? Either, as Long as the Entry Matches."
description: "Raw and cooked versions of the same food are different database entries with different numbers. Mixing them up can throw a log off by a quarter or more, and cooking changes the vitamins in ways a scale can't see."
date: 2026-12-07
author: Jason Vance
tags: [nutrition-science, tracking, data]
draft: false
---

It's one of the first questions anyone asks after buying a kitchen scale. Do I weigh the chicken before it goes in the pan, or after?

The short answer is that either works. The mistake is weighing it one way and logging it the other. That part is simple, and I'll show how big the error gets.

The longer answer is about micronutrients. Cooking changes the weight of the food and also the amount of some vitamins in it, and those are two separate problems.

## Raw and cooked are different foods in the database

USDA's FoodData Central doesn't have one entry for chicken breast. It has "Chicken, broiler or fryers, breast, skinless, boneless, meat only, raw" and a separate entry for the same meat "cooked, roasted." Each has its own numbers per 100 g:

| Food, per 100 g | Calories | Protein |
| --- | --- | --- |
| Chicken breast, raw | 120 | 22.5 g |
| Chicken breast, roasted | 165 | 31.0 g |
| Ground beef 80/20, raw | 254 | 17.2 g |
| Ground beef 80/20 patty, broiled | 270 | 25.8 g |
| White rice, long-grain, raw | 365 | 7.1 g |
| White rice, long-grain, cooked | 130 | 2.7 g |

*Values from USDA FoodData Central, SR Legacy.*

The chicken didn't gain protein in the oven. It lost water. The raw entry is 73.9% water and the roasted one is 65.3%, so the same protein is packed into less weight. Rice goes the other way. It absorbs water, and a gram of cooked rice has about a third of the calories of a gram of dry rice.

USDA calls this cooking yield: the change in a food's weight from moisture loss, water absorption, and fat gained or lost.

## What a mismatch costs

Say you roast a chicken breast, weigh 200 g on the plate, and pick the raw entry because it came up first. You've logged 240 calories and 45 g of protein. The roasted entry says 330 calories and 62 g. Your log is 27% low on everything in that food.

Do it the other way, weighing 200 g raw and picking the roasted entry, and you're 38% high.

Rice is worse. Weigh 150 g of cooked rice, log it against the raw entry, and you've recorded 548 calories for a 195-calorie serving.

In [the post on how many days to track](/blog/how-many-days-to-track-your-food) I separated random noise, which averages out over a week, from error that points the same way every day. This is the second kind. If mismatching is your habit, more days of logging won't fix it.

**So the rule is to match the entry to the state the food was in when you weighed it.** Raw weight goes with a raw entry and cooked weight with a cooked one.

## Raw is the steadier number

If you can do either, I'd weigh raw.

A raw entry describes one thing. A cooked entry describes one particular way of cooking it. Your chicken may have spent longer in the oven than USDA's did, and every extra minute drives off more water. The cooked weight changes with how you cook, while the raw weight is the same whatever you do next.

That isn't always practical. With leftovers, a restaurant meal, or a batch someone else cooked, the cooked weight is all you have. Use it, pick a cooked entry with the closest method, and accept a looser number.

## Fat can leave too

Look at the ground beef rows again. Protein per 100 g goes up 50% from raw to broiled. Calories go up only 6%.

Some of the fat ended up in the pan. By my arithmetic, if all the protein stayed in the patty, 100 g of raw 80/20 beef becomes about 67 g of cooked patty with about 180 calories, down from 254. That's a rough figure built on one assumption, so hold it loosely.

It also only applies if the drippings stay behind. If you pour them over the rice, you ate them.

## Vitamins don't follow the weight

Water leaving concentrates what's left. For protein and most minerals in a roasted piece of meat, that's close to the whole story.

Some vitamins are different. Heat breaks them down and cooking water carries them off, as I touched on in [the post on absorption](/blog/bioavailability-what-you-actually-absorb). The amount in the food goes down, and no adjustment for weight gets it back.

USDA has a table for this. Its Table of Nutrient Retention Factors, last released in 2007, gives the percentage of each nutrient that remains after cooking, for about 290 foods and cooking methods. A few rows:

| Cooking method | Vitamin C | Folate | Thiamin | Potassium |
| --- | --- | --- | --- | --- |
| Greens, stir-fried | 85% | 85% | 90% | 100% |
| Greens, boiled in a little water, drained | 60% | 65% | 85% | 90% |
| Greens, boiled, water used | 70% | 75% | 90% | 100% |
| Legumes, boiled 45 to 75 minutes, drained | 65% | 45% | 60% | 70% |
| Legumes, boiled 2 to 2.5 hours, drained | 65% | 30% | 40% | 65% |

*Percent of the raw food's nutrient remaining after cooking. USDA Table of Nutrient Retention Factors, Release 6.*

Meat has its own rows. Roasted beef keeps 55% of its thiamin and 50% of its vitamin B6. Braised beef eaten without the drippings keeps 55% of its potassium, and with the drippings it keeps all of it.

Two patterns stand out. Vitamin C, folate and thiamin take the biggest losses. And **a lot of what leaves the food is in the cooking water**, so soup and stew keep minerals that boiling and draining throw away.

## Where raw weight misleads

This is the catch in my own advice. Weighing raw and logging a raw entry gets the calories and protein right. It also credits you with the raw food's vitamins.

Take 100 g of raw spinach, which USDA lists at 194 µg of folate. Boil it and drain it, and at 65% retention about 126 µg is left. Logged raw, that spinach fills 49% of a 400 µg folate target. What you ate was closer to 32%.

For the heat-sensitive vitamins, a cooked entry is the better estimate, even though the cooked weight is the shakier one. You can't optimize both with a single entry. For most foods I'd still weigh raw. For vegetables and beans that get boiled, I'd lean toward the cooked entry.

## The cooked numbers are estimates too

In [the post on where the numbers come from](/blog/where-the-numbers-come-from) I said recipe values are calculated with yield and retention factors. Plenty of cooked single foods are too. The retention table's own introduction says nutrient data are frequently lacking for cooked foods, and that most public and private databases use these factors to calculate values when no lab analysis exists.

The factors are blunt. USDA reports them to the nearest 5%, and one row covers a whole class of food. Every leafy green boiled in a little water gets the same 60% for vitamin C, whether it simmered for two minutes or twenty.

So a cooked entry showing 9.8 mg of vitamin C isn't a measurement of your spinach. It's either an analysis of someone else's or a raw value multiplied by a rounded factor. Both are better than assuming nothing was lost, and neither is precise.

Nutrient Logger's whole-food data comes from FoodData Central, so all of this applies to my app as much as anyone's.

## What I'd do with this

**Match the entry to the scale.** Raw weight with a raw entry, cooked weight with a cooked entry. This matters more than anything else in this post.

**Weigh raw when you can.** It's the number that doesn't depend on how long the food cooked.

**For boiled vegetables and beans, prefer a cooked entry.** Or log raw and read vitamin C, folate and thiamin as upper bounds.

**Count the liquid.** If you eat the broth or the drippings, you kept most of what left the food. If you drain it, you didn't.

Getting raw and cooked straight is worth the effort, because that error is large and easy to remove. The vitamin losses are a different matter. They depend on your pot and your timing, and no entry in any database knows those. A week of varied meals is still the right place to [read a bar](/blog/what-100-percent-of-the-rda-means), with the understanding that the cooked vegetables in it are carrying a wider margin than the number shows.

---

*Nutrient Logger tracks 80+ nutrients completely offline. Your food log never leaves your device. Get it on the [App Store](https://apps.apple.com/app/nutrient-logger-food-tracker/id1536557332) or [Google Play](https://play.google.com/store/apps/details?id=com.jasonsapps.nutrientlogger).*
