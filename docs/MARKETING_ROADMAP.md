# Nutrient Logger — Marketing Strategy & Roadmap
*Created July 14, 2026. Companion to APP_STRATEGY.md (product) and WEBSITE_STRATEGY.md (website/content/SEO detail).*

**Situation:** Solid app in a saturated category with a real niche (offline, privacy-respecting, micronutrient-focused). ~300 MAU. No marketing budget, but meaningful time available.

**Strategy in one line:** Fire the spike channels now (launches, featuring, influencer mentions) while the compounding assets (SEO, review count, email list) grow underneath them.

---

## Channel map

| Channel | Type | Cost | Payoff speed | Status |
|---|---|---|---|---|
| App Store listing localization (ASO) | Compounding | Time only | Weeks | Not started |
| Apple editorial featuring nomination | Spike | ~1 hour | Lottery ticket | Not started |
| In-App Events + Custom Product Pages | Compounding | Time only | Weeks | Not started |
| v4.0 launch posts (HN, Product Hunt, Reddit) | Spike | Time only | Days | Not started |
| Micro-influencer outreach (promo codes) | Spike | Free codes | Weeks | Not started |
| Blog / SEO (see WEBSITE_STRATEGY.md) | Compounding | Time only | Months | Landing page done, blog not started |
| Reddit community presence | Hybrid | Ongoing time | Weeks | Not started |
| Email list | Compounding | Free tier | Months | Signup form on landing page |
| Short-form video (experiment) | Hybrid | Time only | Unpredictable | Not started |
| Review flywheel (in-app) | Compounding | Code change | Ongoing | ReviewPrompter exists — verify triggers |
| Paid ads | — | Money | — | **Skip** until organic validates messaging |

---

## Phase 1 — Quick wins (this month)

### 1. Localize the App Store listing for top markets
Germany, Netherlands, Sweden, and Ireland are the top install markets. Localizing the **listing** (not the app) is a weekend of work and targets the highest-intent traffic that exists — people already searching the store. Each locale gets its own title, subtitle, screenshots, and 100-char keyword field. German "Vitamin Tracker" / "Mikronährstoffe" searches have far less competition than English equivalents.

- [x] German (de-DE): title, subtitle, keywords, description, screenshots
- [x] Swedish (sv-SE): title, subtitle, keywords, description, screenshots
- [x] Dutch (nl-NL): title, subtitle, keywords, description, screenshots
- [x] Spanish (es-ES): title, subtitle, keywords, description, screenshots
- [x] French (fr-FR): title, subtitle, keywords, description, screenshots
- [x] Italian (it): title, subtitle, keywords, description, screenshots
- [x] Japanese (ja): title, subtitle, keywords, description, screenshots
- [x] Korean (ko): title, subtitle, keywords, description, screenshots
- [x] Portuguese (pt-BR): title, subtitle, keywords, description, screenshots
- [x] Chinese (zh-Hans): title, subtitle, keywords, description, screenshots
- [x] LLM-draft translations, then native-speaker sanity check (Reddit language subs or Fiverr-level spend if needed)
- [ ] After 30 days: check App Store Connect → Sources for impression/conversion lift per storefront

### 2. Nominate the app for Apple editorial featuring
App Store Connect → "Promote Your App" nomination form. The pitch: **fully offline nutrition tracker — your food log never leaves your device**. This is exactly the privacy narrative Apple features. Free lottery ticket; re-enter for each seasonal moment.

- [x] Write the nomination pitch (privacy/offline angle, indie story, v4.0 feature set) — see APPLE_FEATURING_NOMINATION.md
- [ ] Submit nomination for New Year's resolutions window (submit by ~November 2026)
- [ ] Submit nomination for National Nutrition Month (March 2027; submit by ~January)
- [ ] Re-nominate with each major version

### 3. Set up free App Store visibility surfaces
- [ ] Custom Product Page A: leads with offline/privacy (use for Reddit, HN, blog links)
- [ ] Custom Product Page B: leads with micronutrient depth (use for diet-community links)
- [ ] First In-App Event (e.g., "7-Day Micronutrient Challenge") — events surface in App Store search
- [ ] Compare CPP conversion rates after 30 days; adopt the winning message more broadly

### 4. Launch v4.0 publicly
One good launch shot per major version — v4.0 just shipped, so use it. The bundled-USDA-database architecture is a genuinely good technical story.

- [ ] Show HN post — drafted in HN_LAUNCH_POST.md (title options, body, Q&A prep, timing); complete its pre-flight checklist, then submit
- [ ] Product Hunt launch (screenshots, maker comment, respond all day)
- [ ] r/SideProject, r/iosapps posts (indie narrative: "built this because I couldn't find what I wanted")
- [ ] Link all of the above to the offline/privacy Custom Product Page or landing page, not the raw store link
- [ ] Email blast to existing list announcing v4.0

### 5. Fix the review flywheel
Rating count and recency affect both search rank and conversion — this multiplies every other channel.

- [ ] Verify `ReviewPrompter` triggers at earned-happiness moments (streak milestone, first weekly insight, goal reached) — not on a timer or app-open count
- [ ] Never prompt during or right after logging friction (failed search, unrecognized barcode)
- [ ] Reply to every App Store review, ongoing (replies visible on the listing; shows an alive developer)

---

## Phase 2 — Ongoing engine (weekly rhythm, starting now)

Target: **~10 hrs/week** total marketing time.

### Reddit / community (~4 hrs/week)
Full strategy in WEBSITE_STRATEGY.md. Summary: be helpful first, profile links to the site, never "check out my app." Target subs: r/nutrition, r/carnivore, r/keto, r/vegan, r/Supplements, r/AnimalBased, r/indiehackers.

- [ ] Establish account presence: 2–3 genuinely helpful comments/answers per week
- [ ] After ~4 weeks of history, begin sharing relevant blog posts in discussions
- [ ] Watch for "app recommendation" threads — these are free bottom-funnel placements

### Blog / SEO (~4 hrs/week — one post or video per week)
Full editorial plan in WEBSITE_STRATEGY.md. **Sequencing change from that doc: write bottom-funnel pages first** — those searchers are choosing an app this week.

- [ ] Comparison page: "Cronometer vs MyFitnessPal vs Nutrient Logger" (fair; admit competitor strengths)
- [ ] "Cronometer alternatives without ads" post
- [ ] "Best offline nutrition tracker" post
- [ ] Then pillar content per WEBSITE_STRATEGY.md (micronutrient tracking, diet-specific gaps, privacy, orthodoxy takes)

### Micro-influencer outreach (~2 hrs/week)
The channel the other docs skip. Free promo codes per version + subscription offer codes = free product to give away. The animal-based/carnivore/keto world is full of 2k–50k-follower YouTubers, podcasters, and newsletter writers who answer their own email. The blog's editorial stance makes you legible as "one of us who builds apps."

- [ ] Build a list of 30 niche micro-influencers (YouTube, podcasts, newsletters; prioritize 2k–50k subscribers/followers — big enough to move installs, small enough to answer their own email; for podcasts judge by downloads per episode)
- [ ] Write the pitch template: short personal note, why you built it, code for them + batch for their audience
- [ ] Generate subscription offer codes in App Store Connect
- [ ] Send 10 pitches/month; log responses and mentions
- [ ] After a mention lands: thank them, watch Sources data, offer their audience a dedicated offer code

---

## Phase 3 — Experiments & expansion (month 2+)

### Short-form video experiment (8 weeks, then evaluate)
WEBSITE_STRATEGY.md says skip social media — right call for the follow-me treadmill, but short-form video is interest-based distribution: a zero-follower account can reach 100k people. Time-boxed experiment, one repeatable format.

- [ ] Format: screen-record the app logging a real day of eating → reveal the deficiency insight ("I eat whole foods and was still low on magnesium")
- [ ] Post identical video to TikTok + Reels + Shorts, 1×/week for 8 weeks
- [ ] Evaluate: any video >10k views or measurable install bump → continue; otherwise drop it, having lost only a few hours

### Localized content (per WEBSITE_STRATEGY.md Phase 3)
- [ ] German landing page + 2–3 German blog posts, once English content engine is running
- [ ] Use listing-localization results (Phase 1 #1) to decide whether full app localization is worth it for v4.x

### Press / app roundups (opportunistic)
- [ ] Pitch MacStories, 9to5Mac, iMore, and "best nutrition app" roundup authors when there's a hook (major version, Apple featuring, HN front page). Low hit rate, near-zero cost — batch with influencer outreach.

---

## Ideas from the Dec 4 2026 brainstorm (not scheduled)

The picks from it are v4.7–v4.9 in `APP_ROADMAP.md`, along with the "day in micronutrients" post schedule; the app ideas that weren't picked are in that file's Backlog. Already tracked and still open: the featuring nomination and the comparison and "best offline tracker" pages above, and the Carnivore Diet Guide promo card (`APP_ROADMAP.md`, v4.6).

- [ ] **Custom product pages by diet** — carnivore, keto, plant-based and paleo pages, each with its own first screenshots. Apple now lets a custom product page take keywords from the app's keyword field, so it shows in search for them in place of the default page. Adds to the two pages in Phase 1 #3. Carnivore and keto pages approved Dec 8 2026 (AppStoreListing.md → Custom Product Pages); plant-based submitted the same evening, once a review slot opened (only two submissions can be in review at once). The paleo page went in with the 4.7 update that evening, because its first screenshot shows a 4.7 fix. 4.7's keyword field keeps *carnivore*, *keto*, *vegan* and *paleo* for the four pages.
- [ ] **Answer two reviews** — 37 have no reply. The two worth one: the 3-star from Sep 1 2026 asking for simpler logging, and the 4-star from Aug 30 2026 asking for a free trial. v4.5 shortened logging, and the trial exists.
- [ ] **Coaches as a channel** — free Premium and client offer codes for carnivore and keto coaches, plus a PDF report (30-day averages, gaps, top sources) a client can send them. The report would be a new app feature; today there's only the CSV export.
- [ ] **Free web calculators** — a carnivore gap finder, "how much liver is too much" (the vitamin A and copper upper limits), keto electrolytes. They earn links and double as web pieces for the portfolio. Single-purpose tools, not the web version of the app ruled out below.

---

## Measurement (monthly review — first Monday of each month)

Check App Store Connect, Play Console and Cloudflare Web Analytics (the website, chosen Dec 7 2026 because it's free and cookieless) and record in the log below:

- **Installs by source** (App Store Connect → Sources): which channel is actually moving downloads?
- **Storefront breakdown**: did DE/NL/SE listing localization lift impressions → installs?
- **Custom Product Page conversion**: which message wins?
- **Organic search visitors** (site) and App Store CTR from site
- **Email list size** and open rate on announcements
- **Rating count + average** (per storefront)
- **Influencer outreach**: pitches sent / responses / mentions / install spikes

Rule: after 90 days of data, double down on the top channel and cut the bottom one.

### Tracking links (since Dec 7 2026)

Every link to a store from outside the App Store carries a campaign, so App Store Connect → Analytics → Campaigns and Play Console's UTM report can say which ones bring downloads.

- **App Store:** `https://apps.apple.com/app/nutrient-logger-food-tracker/id1536557332?pt=438865&ct=CAMPAIGN&mt=8`
- **Google Play:** `https://play.google.com/store/apps/details?id=com.jasonsapps.nutrientlogger&referrer=utm_source%3DSOURCE%26utm_medium%3DMEDIUM%26utm_campaign%3DCAMPAIGN`
- **Campaign names:** lowercase letters, digits and dashes, at most 30 characters (App Store Connect's limit). A campaign only shows once at least 5 Apple accounts have installed through it, and only for people who share analytics with developers.
- **The website does this itself** (`website/src/lib/storeLinks.mjs`): `site-home` for the home page buttons, `site-footer` for the footer on every page, and `blog-` plus the post's slug, cut to whole words, for links inside a post. The build fails if two posts would get the same campaign.
- **Custom product pages:** add `ppid=PRODUCT_PAGE_ID&` after the `?` of an App Store link to open a custom product page. On the website, a post with `productPage: carnivore` in its frontmatter does this for every App Store link in the post and for the footer badge; the page IDs are in `CUSTOM_PRODUCT_PAGES` in `storeLinks.mjs`. The two carnivore posts use it since Dec 8 2026.
- **Everything else needs a link made by hand:** newsletter (`email-YYYY-MM`), Reddit (`reddit-SUBREDDIT`), each creator (`creator-NAME`), launches (`hn-launch`, `producthunt`).

---

## Monthly log

| Month | Installs | MAU | Ratings | Top source | Notes |
|---|---|---|---|---|---|
| Jul 2026 (baseline) | | ~300 MAU | | | Phase 1 begins |
| Sep 8–Dec 6 2026 (90 days) | 223 (209 first-time) | | | App Store search, 170 | ChatGPT sent 26, more than every website together (8). Proceeds $59, about 26 cents a download. Top countries: US 94, Germany 33. Impressions fell from about 105 to about 60 a day on Nov 12, when v4.5's listing went live; downloads didn't. The website has no analytics yet; store links tagged Dec 7. |

---

## What NOT to do (agreed constraints)

- **No paid ads** until organic traction validates messaging and CPI math is known.
- **No always-on social accounts** (Twitter/Instagram feeds as a brand-presence chore) — short-form video experiment is the only exception, and it's time-boxed.
- **No web version of the app.**
- **No link-dropping on Reddit** — reputation first, links later.
