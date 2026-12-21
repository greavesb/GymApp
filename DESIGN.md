# GymApp — proposed experience

Design proposal, 2026-12-18. Requirements and screen designs only; no app architecture selected, integrations connected, or real workouts exported. Mockup numbers are synthetic, not workout prescriptions or calculated strength classifications.

## Product direction

A quiet, attractive app for two people to complete three balanced workouts a week, record individual progress, and build a shared castle. Use five tabs in order — **Today**, **Progress**, **Castle**, **Food**, **Sleep**. Put settings behind the profile button. Keep one primary action per screen, short labels, generous spacing, large tap targets, and ink and plum with warm stone and brass accents. Support light/dark appearance and larger text. Show additional information on demand.

No social feed, ads, caption composer, photo sharing, leaderboard, dashboard full of metrics, or empty wellness placeholders. Castle progress belongs mainly in its tab and the end-of-workout celebration. It should not interrupt set logging.

## Screens and sub-pages

| Screen | Main content and actions |
| --- | --- |
| Today | Next workout, each person's weekly attendance, and the remaining two sessions. Start or resume is the primary action. |
| Workout preview | Ordered exercises, approximately 40 minutes, and per-person sets/reps/weights. See targets, swap an exercise, adjust personal emphasis, start. |
| Active workout | Current exercise and set number, editable target, Save Set, and Next Exercise. Start on the signed-in lifter. Partner logging is an explicit switch with separate set positions. Offer rest guidance between sets. |
| Exercise reference / swap sheet | Picture or technique reference; alternatives filtered by equipment and movement/muscle role. Changes affect one person unless applied to both explicitly. |
| Workout complete | Each person's actual duration, personal records/achievement, Health status, and one Strava export button for the appropriate account. No caption or photo step. |
| Progress | Person switcher, attendance history, exercise list, recent records and current levels. Tap an exercise for its history, next level target, and compact source information. |
| Workout history detail | Recorded sets, person, duration, edit/correction controls, and export status. Changes do not silently create another external activity. |
| Castle | One castle scene with earned banners mounted on the walls, physical previews of planned structures, and a milestone list with colored earned banners and muted upcoming banners. Select a planned component to see its location and requirement. |
| Settings | Profile/device owner, equipment/preferences, connections, privacy, export/delete data. Health and Strava connections are separate from the selected lifter. |
| Sleep and Nutrition | Optional tabs for the owner of this phone. Sleep shows duration and recent trend. Nutrition groups the diary by meal, shows daily targets, and supports barcode/name lookup, verified gram portions, saved meals, and daily schedules. |

Flow: **Today → preview → log sets → complete → optionally export**. Progress and Castle are secondary destinations. A failed export leaves the workout saved and offers a retry; permission denial does not block logging.

## Weekly programming proposal

Confirmed direction is one upper, one lower, and one full-body visit each week at approximately 40 minutes. Keep the five named anchor exercises weekly. Rotate accessories as often as week to week, match replacements to movement purpose, and use each person’s logged history for targets. These are illustrative sessions.

| Visit | Week A | Week B | Coverage |
| --- | --- | --- | --- |
| Upper | Dumbbell bench press, pull-ups, low row, triceps dips | Dumbbell bench press, pull-ups, chest-supported dumbbell row, triceps dips | Chest, vertical and horizontal pulling, triceps |
| Lower | Squat, glute bridge, seated leg curl, reverse lunge | Squat, glute bridge, lying leg curl, split squat | Quads, glutes, hamstrings, unilateral leg work |
| Full body | Romanian deadlift, dumbbell overhead press, lat pulldown, step-up | Kettlebell deadlift, machine shoulder press, cable row, step-up | Hip hinge, vertical press, upper pull, unilateral legs |

Proposed generator behavior is to track weekly movement coverage and anchor completion per lifter, then choose exercises from the available equipment. Rotate accessories only when the replacement serves the same role. Keep an exercise and its alternatives distinct in history. Prefer previously used moves when they allow useful progression comparisons, while giving each user room for personal preferences and variation.

Squats, dumbbell bench press, pull-ups, triceps dips, and glute bridges are weekly anchors for each person. Agree the squat, pull-up, dip, and bridge variants during setup; assisted work still counts toward completing the programmed movement. An occupied station should produce a suitable replacement or reordering, not force the user to wait. If an anchor is replaced, track it as still pending for the week rather than falsely marking that exact exercise completed.

Planning budget: roughly 5 minutes for preparation/warm-up, 30–32 for main work and rest, and 3–5 for transitions/finishing. Draft working range: 2–3 work sets per exercise; exact sets and rep targets require program review. Realistic paired-session timing must be checked in use; drop an optional accessory before rushing required movements or rest.

Proposed progression rule is to first build reps inside a per-exercise range at the same load. When the lifter reaches the high end on all work sets at acceptable effort, offer the smallest configured load increase and move the target back to the low end. For example, three sets of 12 at a demo load of 25 lb per dumbbell might lead to three sets of 8 at 30 lb, if that is the available increment and the lifter accepts it. A missed target, missing effort input, or incomplete history holds the increase. Calibrate new exercises and assistance with the lifter. Store total barbell load, per-dumbbell load, assistance, and bodyweight distinctly. Record optional effort simply, such as Easy, About right, or Hard. Rules, ranges, and progression criteria are proposed for review.

The adjusted demo shows Week A and Week B, separate set queues per lifter, a sample increase, and an optional hold. It uses synthetic data.

Equipment confirmed: squat racks, barbells, adjustable benches, dumbbells, kettlebells, bands, Smith machines, adjustable cables, common machines including abductor/adductor, leg curl, low row and pulldown, and yoga mats. Model gym availability without assuming every gym has identical machines or increments.

## Strava — minimal direct export

Proposed payload: an activity titled **Weight Training**, type `WeightTraining`, the person's workout start time, and actual duration in seconds. Omit description, photos, sets, reps, calorie values, and heart rate. Strava's manual-activity endpoint supports this with `activity:write` authorization. [Strava activity API](https://developers.strava.com/docs/reference/#api-Activities-createActivity).

Each person connects their own account through OAuth. Keep the client secret and tokens out of Git and the mobile bundle; select protected storage/token handling during architecture review. [Strava authentication](https://developers.strava.com/docs/authentication/).

Proposed UX: export your own completed workout from your signed-in profile after both people can log together. Exporting a partner's record is not implicitly authorized by logging it. If partner export is wanted, define explicit delegation separately. Store remote activity IDs and an export ledger; block repeated taps and reconcile an ambiguous timeout before creating another activity. Respect each account's privacy settings.

Current setup dependency: Strava documents a subscription requirement for registering an API app, initially limited to its owner, with a dashboard upgrade to 10 athletes. Verify this in the chosen account before implementation. No account has been connected or subscription purchased. [Getting started](https://developers.strava.com/docs/getting-started/).

## Apple Health, Fitness, and Watch

HealthKit can save workout summaries and associated samples with per-data-type authorization. Health/Fitness presentation and Activity rings use those records; they are not independent exports to two services. A native iOS HealthKit capability is required, which constrains a browser-only architecture. [Workout records](https://developer.apple.com/documentation/healthkit/hkworkout), [authorization](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data).

**Watch wearer:** confirmed first-version workflow uses Apple's existing Strength Training workout on the Watch, then links the matching Health workout to the GymApp session. Read available heart rate and active-energy estimates with permission. Keep the original Health workout; do not write a second copy or duplicate its energy samples. A custom Watch companion could later start/stop tracking from GymApp, but is additional scope. Watch workout sessions use sensor information for energy estimation. [Watch workout sessions](https://developer.apple.com/documentation/healthkit/running-workout-sessions).

**Phone-only user:** export a strength workout with duration. Offer a clearly labeled active-calorie estimate only after selecting and validating a method using that person's inputs. No heart-rate measurement is available from the stated setup; never reuse the partner's calories or present estimated energy as measured. Until the estimator has adequate inputs, show calories unavailable and still save duration. Calorie-estimation method remains an open design item, not a completed feature.

Workout duration and Apple Exercise-ring credit are different concepts. Apple's documented contribution rules differ for iOS-saved workouts and Watch-recorded sessions; active-energy samples matter. Do not promise identical ring credit across both devices. Validate the intended workflow on both actual device configurations. [Activity-ring rules](https://developer.apple.com/documentation/healthkit/hkworkout#Fill-the-Activity-rings).

**Correct person, correct phone:** a phone's Health store belongs to its owner. If someone logs a partner's sets, sync the workout to that partner's GymApp profile and let their own device write to their Health store. Selecting another lifter must never redirect Health writes into the wrong person's store.

**One export route per destination:** Strava can write workouts back into Health and can auto-import Apple Watch workouts. Its Health bridge does not import third-party Health workouts generally. Therefore use direct GymApp → Strava export, detect/match existing workouts, and guide users to avoid competing automatic routes for these sessions. Do not rely on Health as a relay to Strava. [Strava's Health sync rules](https://support.strava.com/en-us/articles/15402024-apple-health-and-strava).

## Sleep and nutrition

Include both in the current proposed scope, opt-in per person. Separate the two personal tabs from the logging flow. Private records and wellness inputs belong to the person's profile. A partner can still log exercise sets without seeing sleep or food entries.

- **Sleep** reads available sleep records from Apple Health with separate consent. Summarize total asleep time without double-counting overlapping samples and show recent nights. Keep unavailable readings explicit. [Apple sleep analysis](https://developer.apple.com/documentation/healthkit/hkcategorytypeidentifier/sleepanalysis)
- **Nutrition** offers name search or barcode scan for product lookup. Confirm the matched brand, product, and size before applying nutrient values to weighed grams. Show daily calories and macros with available micronutrients in details. Offer name search if the barcode returns no match, with missing values shown as unknown. A barcode identifies a product. The provider supplies its nutrition values. USDA FoodData Central is a candidate for name search and branded GTIN/UPC matching. Apple VisionKit is a candidate for scanning on supported iPhones. Evaluate actual shopping-market coverage and matching against real products during integration testing. [FoodData Central API](https://fdc.nal.usda.gov/api-guide/) · [USDA branded foods](https://fdc.nal.usda.gov/faq/) · [Apple VisionKit](https://developer.apple.com/documentation/visionkit/datascannerviewcontroller)
- **Workout suggestions** can draw on available sleep trends and nutrition logs with separate opt-in for their use. Start with optional changes such as holding a planned increase or reducing accessory volume when there is a meaningful change relative to the person’s usual data. Show the reason and always allow keeping the original plan. A partial log may warrant a check-in but provides insufficient evidence to infer under-fueling. Missing data leaves ordinary progression available. A nutrition shortfall can only inform a suggestion when the opt-in user has confirmed a meaningful target and reliable tracking context. Thresholds and how the two inputs affect suggestions still need review.

## Nutrition diary

Cronometer is a reference for diary groups, custom meals, and one-tap repeating items. GymApp uses its own navigation and screen design. [Cronometer diary groups](https://support.cronometer.com/hc/en-us/articles/360019002571-Mobile-Diary-Groups) · [Custom meals](https://support.cronometer.com/hc/en-us/articles/17687459173908-Create-Custom-Meal) · [Repeating foods](https://support.cronometer.com/hc/en-us/articles/16510562495764-Mobile-Set-Repeating-Foods)

- **Daily view.** Show logged calories and macros against targets, then Breakfast, Lunch, Dinner, and Snacks. Each group offers a direct add action. Selecting a past date shows that day’s entries. Keep detailed micronutrients one step away.
- **Food entry.** Scan a barcode or search a product name. Display the brand and label serving size with calories, protein, carbs, and fat per serving. Accept the actual weighed grams and show the recalculated portion. A correction is an override for that entry, with provider values preserved. Scale only where a verified gram serving or mass basis exists. If only volume is provided, ask for a label gram weight instead of assuming a conversion.
- **Saved meals.** Give a group of foods a name and save its ingredients and default amounts. On re-log, open an editable copy. Log this Meal saves a snapshot for that date. Update Saved Meal changes the future preset explicitly. One-off meals and individual items use the same diary and totals.
- **Daily schedules.** Choose a named meal and diary group. Any saved meal can be scheduled daily in any group. A homemade latte in Breakfast is one example. Tap Log to count the default amounts, or Review to change today's portion. The pending meal contributes zero until confirmed. Production needs a start date, pause and skip controls, and duplicate protection keyed by owner, schedule, and local date. Changes do not rewrite older diary entries.
- **Targets.** Support a fixed calorie target or a maintenance-based target with a deficit. If the maintenance baseline excludes separately tracked exercise, let the user add eligible active energy once. If TDEE already includes that exercise, use TDEE minus the configured deficit. Show the contributing values and energy source. Deduplicate matched Watch/GymApp sessions and use one approved active-energy source per workout. Ignore unrelated Strava copies. Preserve the settings and applied credit used for historical daily totals. Let users enter a protein minimum and carb/fat targets. Example values in the demo illustrate the calculation.
- **Food catalog.** Evaluate USDA FoodData Central as the primary source. It offers generic foods and hundreds of thousands of branded entries with UPC/GTIN information. Evaluate Open Food Facts as a supplemental barcode source if coverage warrants it, including licensing and source attribution. Keep the provider and product identity on each match. Test exact matches on representative grocery products before selecting a source. [USDA FoodData Central API](https://fdc.nal.usda.gov/api-guide/) · [Branded catalog](https://fdc.nal.usda.gov/food-search/?type=Branded) · [Open Food Facts API](https://openfoodfacts.github.io/openfoodfacts-server/api/)

The revised demo includes sample foods, serving verification, target controls, editable templates and daily pending meals. The live product catalog, camera, Health energy import and cross-device persistence remain integration work.

## Castle milestones

Render earned exercise banners on the existing castle structures. Use muted banner previews in the milestone list and show the next attainable tier and its remaining gap when a verified threshold is available. Use shape/status labels as well as color. Show planned structures in place with dashed outlines. Selecting the gatehouse highlights the entrance and selecting the east tower highlights the tower site. Completing the upgrade replaces the outline with built artwork. Keep attendance and exercise achievements separate. The mockup uses illustrative thresholds and castle artwork.

## Open decisions before implementation

- Confirm anchor variants and assistance conventions, rep ranges, effort input, and progression increments.
- Choose and verify benchmark coverage and tier mapping. Unsupported movements may still show personal records.
- Confirm which wellness changes can affect workout suggestions, what counts as reliable nutrition context, and sharing settings. Proposed adjustment is opt-in and reversible.
- Choose the phone-only calorie estimation method, export ownership rules, and duration/pause rules. The original Watch Workout path remains confirmed.
- Confirm operating budget, iOS/watchOS versions, and installation method before selecting technologies.

Only synthetic personal data appears in the mockup.
