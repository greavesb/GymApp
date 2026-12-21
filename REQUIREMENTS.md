# Requirements

## Confirmed context

- CTX-001: Two collaborators use a shared GitHub repository and separate Codex conversations.
- CTX-002: The intended product is a private mobile app. The product combines shared workout consistency, individual lifting progress, and guided routines; detailed first-release behavior remains in discovery.
- GOV-001: Maintain shared requirements, decisions, progress, and handoff documentation.
- GOV-002: Support independent feature development without overwriting each other's work.
- SEC-001: Credentials, API secrets, and personal user data must never be committed to GitHub.
- PROC-001: Establish functional requirements before selecting architecture or implementing the app.
- TECH-001: Evaluate complexity, operating costs, maintainability, security, and phone installation before selecting technologies.

These reflect the initial request. Individual product requirements and the lightweight game direction below are confirmed; the consolidated first-release checklist and unresolved behavior still need review.

## Confirmed product requirements — 2026-12-18

- PLAT-001: Target iPhone use. Confirmed acceptance devices are iPhone 16 Pro and iPhone 11, both reported on iOS 27.2.1.
- SHARE-001: Workout records may be shared between the two users. Each phone defaults to its signed-in owner. Either phone can explicitly switch to partner logging. Permissions for editing/deleting existing records remain to be finalized.
- NET-001: Offline operation is not required; an internet connection may be required.
- GOAL-001: Support a goal of three gym visits per person per week. Solo visits count toward the attending person's goal; a joint visit counts for each attendee. Users usually train together. How a week is defined and what counts as a completed visit remain open.
- PROG-001: Encourage individual personal bests in lifts, including increased weight or repetitions. Personal-best comparison rules remain open; personal bests are specific to each person. Target suggestions are covered by PROG-002.
- GUIDE-001: Desired feature: provide instruction and guide workout routines. The user cited Runna's structure as motivation; this is a reference for the desired experience, not a commitment to replicate its features. The app should suggest workouts while allowing users to choose their own exercises. Exercise pictures or links are requested under MEDIA-001; other instruction formats and first-release priority remain open.
- FLEX-001: Allow users to adapt suggested workouts, including substituting exercises when equipment is occupied. Whether the app should suggest alternatives, and how substitutions affect future recommendations, remain open.
- ROUTINE-001: Generally suggest a common exercise routine with individual weight and repetition targets. Allow each person's exercise selection to differ, including a different emphasis on muscle groups. Identical routines are not required. How preferences are entered and how much of a routine is shared remain open.
- SESSION-001: Aim suggested workouts at approximately 40 minutes. This is a planning target, not a confirmed minimum duration for attendance credit. Whether it includes warm-up and rest remains open.
- PROG-002: Suggest individual sets, repetition targets, and weights based on previous workouts; allow the user to override suggestions. Initial targets without history, progression rules, and responses to missed targets remain open. No recommendation algorithm or AI dependency has been selected.
- MEDIA-001: Provide an exercise picture or a link to a picture to help users identify/understand the exercise. Image sources, coverage, and fallback behavior remain open; video is not a confirmed requirement.
- GAME-001: Include cooperative gamification using a shared castle-building and defense theme. The user selected the lightweight experience for the first release; detailed reward rules remain to be finalized.
- GAME-002: Start with a growing shared castle, a small set of upgrade choices, and a brief weekly defense celebration. Defer deeper game mechanics until later releases.
- EQUIP-001: Support squat racks, barbells, adjustable benches, dumbbells, kettlebells, resistance bands, Smith machines, adjustable cable machines, common machines (including abductor/adductor, leg curl, low row, and pulldown), and yoga mats. Track gym-specific availability and increments; do not assume machines have interchangeable loads.
- LOG-001: Default to single-person logging on the signed-in user’s phone. Provide an explicit partner logging action. Save and advance individual sets within an exercise before advancing to the next exercise. Associate each result and set position with the person who performed it. Concurrent edits and correction behavior remain open.
- UNIT-001: Use pounds (lb) for weight entry and display.
- BENCH-001: Required in-app experience: calculate individual exercise strength levels from external benchmarks and use them to motivate achievements. User explicitly rejects external links as a substitute. Broad exercise coverage remains the goal; a partial candidate dataset is imported and gaps remain.
- BENCH-002: Rejected/superseded: external standards links do not satisfy the benchmark requirement. Preserve this ID to prevent another conversation from treating the earlier link proposal as accepted. See D-011.
- BENCH-003: Show attainable upcoming exercise milestones and the remaining gap. Display earned banners in color on the actual castle and show relevant future banners muted. Thresholds and award/correction behavior need review.

- UX-001: The app must be aesthetic, clean, and minimalist. Avoid unnecessary content/features. Prioritize quick workout planning and logging; expose details on demand.
- PLAN-001: Suggest structured approximately 40-minute visits, including exercise, sets, weight/assistance, and reps for each person. Preferred weekly split: one upper-body, one lower-body, and one full-body session. Vary sessions and rotate appropriate accessories as often as week to week. Design the rotation around balanced coverage and measurable progression. Specific programming and timing are proposed in DESIGN.md.
- PLAN-002: Balance muscle groups across the plan; lower-body work must cover glutes, hamstrings, and quads. Preserve this intent when substituting exercises.
- PLAN-003: Include squats, dumbbell bench press, pull-ups, triceps dips, and glute bridges every week for each person. Exercise variants and assistance are to be confirmed; an exact anchor exercise must not be falsely marked completed after a different substitute.
- EXPORT-001: After saving a workout, offer simple Strava export of a weight-training activity with its duration. Use a neutral required activity name and start timestamp; no descriptive caption or photos. Do not send set details, heart rate, or calories to Strava in this minimal scope.
- HEALTH-001: Integrate with Apple Health for strength-workout duration and active energy/calories where available; make the resulting workout available to Apple's Health/Fitness ecosystem. Distinguish workout duration from Activity-ring credit and sensor-informed calories from phone-only estimates. Feasibility and platform constraints are documented in DESIGN.md; integration is not implemented.
- HEALTH-002: Support one Watch-wearing and one phone-only user. Confirmed first-version workflow: the Watch wearer starts Apple's native Workout app, and GymApp links the matching Health workout after logging sets. Do not create a duplicate Health workout or energy samples. A custom Watch companion is deferred.
- HEALTH-003: Keep Health ownership separate from the selected lifter. Either phone may log both people, but Health writes occur on the correct person's own device. External connections and private health-data sharing require per-person authorization.
- FUTURE-001 (ID retained): Include opt-in Apple Health sleep import in the current scope, with separate per-person permission. Show sleep duration and recent trends.
- FUTURE-002 (ID retained): Include optional ad-free food logging by barcode lookup or product-name search. Fetch the matched product’s nutrition facts, confirm the match, and scale values to the weighed portion in grams. Show calories, macros, and available micronutrients. A missing nutrient stays unknown.

- PLAN-004: Use progressive overload to inform exercise, sets, rep, and load targets. Compare actual performance to each person’s prior targets on the same exercise variant and equipment. Propose adding reps within a range before increasing load by an available increment. Keep early suggestions editable and show the reason for an increase or hold.
- GAME-003: Place earned banners on visible castle structures and show the physical location of planned additions, including gate defenses and towers. Show upcoming and earned milestones, with muted future banners and colored earned banners.
- WELL-001: Use opt-in sleep and nutrition data to inform workout suggestions. Proposed behavior is explainable, optional adjustments with an override. Handle missing or incomplete data explicitly and keep normal programming available without wellness data. Do not share sleep and food logs with the partner by default.
- NUTR-001: Show a daily food diary grouped into Breakfast, Lunch, Dinner, and Snacks. Show consumed calories and macros against personal daily targets, including minimum targets such as protein. Keep available micronutrients in detail.
- NUTR-002: Look up individual foods by product barcode or name using a broad catalog. Show matched brand/product, serving size in grams, and calories/macros per serving before logging. Allow correction for the entry and show values scaled to the grams consumed. Preserve missing nutrient values and provide a no-match state.
- NUTR-003: Create a named meal from multiple foods and save it for reuse. Each time it is logged, allow adding/removing ingredients and changing their gram amounts. Changes to one entry leave the saved meal and earlier diary entries intact unless the user explicitly saves an updated template.
- NUTR-004: Schedule any named meal daily in any diary group. Show its occurrence as pending until the user taps Log. A latte in Breakfast is an example. Allow review, adjustment, or skipping an occurrence. Count it at most once per local date.
- NUTR-005: Let users choose fixed energy targets or targets based on a maintenance/TDEE estimate and a configured deficit. Support optional exercise adjustment with an explicit distinction between a baseline that excludes exercise and a TDEE that already includes it. Never count the same workout twice. Show personalized protein minimums and other macro targets. The user’s examples are configurable values.


## Requested iOS revision — current acceptance criteria

The supplied update plan confirms this revision of the existing native app. These criteria supersede conflicting draft examples below. Other proposed defaults remain open.

- UX-002 — Today and Progress share the selected lifter and accent. Castle uses its own palette. Food and Sleep are separate owner-only tabs. Use scalable Montserrat.
- NUTR-006 — Keep liquids in ml, support kJ-only labels, preserve unknowns and old snapshots. Allow percentage macros totaling 100 and editable minimum, maximum or range rules for all eight nutrients. Show incomplete and unfinished days conservatively.
- HEALTH-004 — Automatically refresh authorized sleep, linked details and daily workout energy. Prefer non-Strava copies at 60% overlap of the shorter interval. Only credit a baseline excluding exercise.
- LOG-002 — Allow extra sets and distinct library exercises before finishing. Judge progression on the planned sets. Chart daily volume or bodyweight reps by lifter.
- GAME-004 — Show the weekly gate and tower requirements, unique earned banners, milestones and nine trophy positions across both lifters and Together. Respect Reduce Motion.
- EXPORT-002 — Replace API posting with an owner-only FIT file containing strength sets and a separate manual upload step. Preserve household workout sync and local Health identifiers.

## Scope review — remaining proposed defaults

These defaults are proposals awaiting user review; they do not override confirmed requirements. Approving this section and the checklist below establishes the functional baseline for technology evaluation. Implementation details can then be refined without reopening settled product scope.

1. **Attendance:** use Monday–Sunday in one shared timezone. A person taps Finish Workout after logging at least one completed set to count a visit. Count at most one visit per person per calendar day. Forty minutes is a planning target, not a minimum attendance requirement. Corrected/deleted sessions recalculate weekly attendance.
2. **Shared editing:** each person opens their own logging view. Partner logging requires an explicit switch. Existing-record editing and deletion permissions remain proposed. Make the selected lifter clear, retain who entered/edited the record, and confirm deletions. Detect concurrent changes rather than silently overwriting another edit.
3. **Logging and progress:** record exercise, sets, actual reps, and pounds, with optional notes. Label per-dumbbell load versus total barbell load and keep exercise variants distinct. Recognize highest weight and most reps at the same weight as separate personal records; recompute after corrections. The first recorded result establishes a baseline.
4. **Guidance:** use the preferred upper/lower/full-body sequence and weekly anchors, plus each person's selected muscle-group emphasis, aiming for 40 minutes including warm-up/rest (timing inclusion proposed). Let users add, skip, reorder, or replace exercises. A swap affects the selected person unless explicitly applied to both. Users choose initial weights when history is absent; later editable suggestions use their own completed results. Use each person’s completed sets and selected effort signal to propose progressive overload. Hold progression after missed targets. Rotate accessories while preserving movement-pattern coverage. See DESIGN.md for the proposed progression and wellness rules.
5. **Castle:** count each person's first three weekly visits toward shared building contributions; retain accumulated progress across missed weeks. Duplicate saves produce no extra credit. Personal-best trophies are separate from attendance rewards. Corrections update contribution totals without erasing already-built castle upgrades; exact upgrade costs/art can be settled during design.
6. **Privacy and reliability:** limit access to the two invited users, keep their profiles distinct, sync shared records, and show whether a save succeeded. Keep unsaved form entries available for retry during the active session; full offline use remains out of scope. Include personal-data export and deletion, and assess backup/recovery during technology selection. Real records remain outside the repository.
7. **Benchmarks, references, and scope:** automatic in-app exercise ratings and achievements are required; external standards links are rejected as a substitute. Exercise pictures or picture references remain requested, with media sourcing unresolved. Strava export and Apple Health integration are now requested for launch. Propose deferring reminders, advanced analytics, and videos. Include opt-in sleep and nutrition. Use their inputs for explainable workout suggestions, with standard suggestions available to anyone who leaves them disabled. Deeper game mechanics remain deferred; lightweight benchmark trophies are within the requested achievement direction.

## Proposed interface and integrations

See [DESIGN.md](DESIGN.md) for the five-tab structure, sub-pages, workout flow, draft weekly programming, integration evidence, and remaining decisions. The mockups are design prototypes outside the app repository; their values are synthetic. This proposal does not approve architecture or implement any export.

## Inputs for technology comparison

- Acceptable recurring operating budget, plus any separate annual developer/distribution fee.
- Apple Health requires evaluation of an iOS app with native HealthKit access; a browser-only solution does not meet that integration requirement. Compare native and cross-platform options with appropriate native integration, installation, and signing costs.
- iOS versions to support. Rating-profile fields (for example bodyweight and comparison category) and their sharing rules must be selected; do not store actual personal values in Git.

## Consolidated first-release checklist — draft for review

This groups the confirmed direction into a proposed first-release scope. Core priority is proposed except for the explicitly selected lightweight game scope. Detailed acceptance examples below remain drafts.

| Area | Proposed first-release behavior | Requirement IDs | Priority |
| --- | --- | --- | --- |
| Phone access and sharing | Two iPhone users can access shared progress and enter results for either person from either phone; internet may be required | PLAT-001, SHARE-001, LOG-001, NET-001 | Core |
| Weekly consistency | Track three visits per person, including solo visits | GOAL-001 | Core |
| Suggested workouts | About 40 minutes; upper/lower/full-body sequence, balanced muscle groups, weekly anchors, per-person targets, and gym-specific equipment | GUIDE-001, ROUTINE-001, SESSION-001, EQUIP-001, PLAN-001–003 | Core |
| Flexible exercise selection | Let users substitute exercises during a suggested routine | FLEX-001 | Core |
| Individual guidance and logging | Suggest sets/reps/weights from each person's history, allow overrides, and record actual results in pounds | PROG-002, LOG-001, UNIT-001 | Core |
| Personal progress | Recognize individual weight and rep personal bests | PROG-001 | Core |
| Automatic exercise levels and achievements | Calculate in-app exercise ratings and unlock achievements; validate source coverage and tier rules | BENCH-001, BENCH-003 | Required direction; coverage/model review pending |
| Exercise reference | Show a picture or link from the exercise | MEDIA-001 | Core |
| Minimal interface | Five tabs; focus on quick logging and reveal detail on demand | UX-001 | Required design direction |
| Strava export | Save then export weight-training activity and duration without caption/photos | EXPORT-001 | Requested for launch |
| Apple Health | Correct-person workout/energy handling and existing Watch-workout linking; validate calories and ring behavior | HEALTH-001–003 | Requested for launch |
| Nutrition and sleep | Private daily diary with targets, barcode/name lookup, named meals, and confirmed daily schedules. Apple Health sleep and opt-in workout inputs | NUTR-001–005, FUTURE-001, FUTURE-002, WELL-001 | Requested for current scope |
| Cooperative castle | Show visible built and planned structures, mounted earned banners, next milestones, and a weekly defense celebration | GAME-001, GAME-002, GAME-003, BENCH-003 | First release direction |
| Expanded game | Consider deeper building, battle, and resource-management mechanics after the first release | GAME-002 | Later confirmed |

Before scope approval, finalize the applicable acceptance examples, edit/delete permissions, week/completion rules, progression behavior, and data-handling expectations. Benchmark coverage and rating rules are again part of first-release scope review. Keep proposed defaults distinct from confirmed decisions.

### Candidate acceptance examples — proposed, not approved

- Weekly consistency: after two joint qualifying visits, both users show 2/3. If one attends alone a third time, that person shows 3/3 and the other remains at 2/3. The definition of a qualifying visit and week boundary are pending.
- Individual progress: using synthetic data, if a person's previous best at a given weight for a lift was eight reps and they record nine, recognize their improvement without changing the other person's record. Exact personal-best comparison rules are pending.
- Guided session: suggest an ordered routine with per-person targets, allow each user to vary exercise selection, and record each person's actual results. Suggest sets/reps/weights from that person's history and let them override the targets. Exact progression rules are pending.
- Equipment substitution: when a suggested machine is occupied, allow a user to choose a different exercise and record the exercise actually performed. Whether that change also updates the partner's session or future routines requires agreement; do not assume either behavior.
- Personalization: support a common core of exercises while allowing different muscle-group emphases and individual targets. The proportion of shared exercises is not fixed.
- Workout duration: aim a suggested routine at approximately 40 minutes; let the user adapt it. The time-estimation method and included activities are pending.
- Exercise reference: from an exercise in the routine, show a relevant picture or an identifiable link to one. The content source and unavailable-image behavior are pending.
- Shared logging: when either phone records a set for person B, update B's history and personal records, not the person holding the phone. Show whose set is being entered. Duplicate submission must not create extra sets or attendance/game credit.
- Weight units: show pounds consistently on suggested targets, entered sets, history, and comparisons. Each exercise must define whether a weight means total load or one implement before comparisons are enabled.
- Automatic levels: calculate and display the exercise tier inside the app, showing its basis and distinguishing estimated performance from measured results. An external link alone fails acceptance. Missing inputs or unsupported exercises must not receive invented population rankings.
- Benchmark achievements: crossing an approved exercise-tier threshold unlocks the associated achievement once for that person; the partner can see it. Duplicate saves and source refreshes do not repeatedly award it. Exact tier mapping and correction rules remain proposed design work.

- Program coverage: the proposed week includes the five required anchor exercises and covers lower-body glutes, hamstrings, and quads. Equipment swaps preserve muscle/movement intent and disclose which anchors remain pending.
- Strava minimal export: the correct person's saved session produces one WeightTraining activity with its actual duration and neutral title/start time; no caption or photos. Repeated taps do not duplicate it; ambiguous network results require reconciliation.
- Health ownership: logging person B on person A's phone never writes B's workout into A's Health store. B's device can complete its own pending Health save.
- Watch linking: associate the existing Watch workout and available active energy with the matching GymApp session; do not write another copy. Unavailable Health readings are not treated as zero or proof of denied read permission.
- No Watch: save duration and distinguish an approved calorie estimate from sensor-informed energy; missing estimation inputs leave calories unavailable. Do not reuse the partner's energy values.
- Minimality: primary navigation contains only launch features. Sleep and nutrition live in optional personal views. Keep the main navigation focused and active workout logging free of wellness prompts.

- Set flow: completing set 1 of 3 shows set 2 of the same exercise. Completing the last set offers Next Exercise. Partner logging keeps each person's set position independent. Switching back preserves progress.
- Rotation: two example weeks contain the same five anchors and balanced coverage, with variation in accessories and individualized targets.
- Overload: hitting the rep ceiling with acceptable effort on all work sets can lead to a small increase and a lower rep target. Incomplete sets or missing history do not trigger a weight increase.
- Food lookup: barcode and name lookup both resolve a product match. A 150 g portion scales a 100 g serving basis by 1.5. Show a no-match state and unknown nutrient values.
- Castle: earned banners appear on the castle. Upcoming banners display muted with the next threshold or distance. Selecting Gatehouse highlights the planned location at the entrance.

- Daily diary: 90 g of logged protein toward a 120 g minimum displays 75%. Totals include individual food and meal entries under their chosen categories.
- Serving verification: a label with 10 g protein per 100 g yields 15 g for a 150 g entry. A local label correction changes the entry’s calculation and preserves the provider record.
- Meal reuse: re-log a saved meal with one ingredient removed and a different portion. Its original template and earlier entries remain unchanged.
- Scheduled latte: show an uncounted Breakfast occurrence. Tapping Log adds it once; a second day has its own pending occurrence.
- Energy calculation: with a 2,100 kcal base that excludes tracked exercise, a 250 kcal deficit and 180 kcal of credited exercise yield a 2,030 kcal target. With an inclusive TDEE estimate or a fixed target, do not add exercise separately.

## Benchmark and image source review — updated 2026-12-18

The user requires in-app standards-based achievements and authorizes finding reusable data or independently building a benchmark database. External links are not an accepted fallback. Do not copy restricted representative values into a relabeled database.

Imported a review candidate at [data/benchmarks/fitnessvolt/README.md](data/benchmarks/fitnessvolt/README.md): 14 exercises, both comparison sexes, 266 groups, and 2,054 percentile thresholds in pounds. Provenance, source populations, license attribution, completeness, and validations are included. It is a partial source, not an approved final classification model or full exercise catalog.

The data README documents the source evaluations and coverage limitations. Additional machine, cable, and dumbbell coverage remains unresolved. JustGains samples were inspected privately and are not redistributed. No Strength Level tables or images were imported. Media sourcing remains independent of benchmark sourcing.

Proposed model: select a suitable comparison population, map approved thresholds to exercise tiers, and award castle trophies for first-time tier achievements. Keep benchmark-derived levels and independently authored provisional targets visibly distinct. No numeric tier mapping or provisional exercise targets have been chosen. Preserve load conventions and exercise variants; do not use a benchmark as an automatic workout prescription.

## Castle experience — lightweight direction selected

Confirmed: start with a growing castle, a small set of upgrade choices, and a weekly defense celebration. More game mechanics come later. The following working reward rules support that experience; numerical balancing, event timing, and correction behavior remain to be finalized.

- **Build together:** each person's first three qualifying weekly visits earns a building contribution. Joint sessions contribute once per attendee; solo sessions contribute for the attendee. Thus, the weekly shared target has six contributions, while each person's attendance remains visible separately.
- **Choose an upgrade:** pool contributions toward a shared gate, wall, tower, or courtyard upgrade. Keep the first version to a small set of visible upgrades; elaborate resource management is optional later scope.
- **Defend each week:** a defense meter fills with weekly contributions. When both users meet their three-visit goal, unlock a short successful-defense scene or story. Keep permanent upgrades when a week is missed; exact event timing remains undecided.
- **Celebrate personal bests:** award personal banners or trophy-room entries for improvements against one's own history. Avoid ranking partners by absolute weight or total load. These are celebrations, not required resources for castle defense.
- **Reward consistency:** make ordinary completed sessions worthwhile without requiring a personal best. Extra visits or extra weight do not buy extra defense power in this proposed initial design. No lost castle buildings or punitive missed-day mechanics are proposed.

Selected first-release slice: one shared castle view, weekly contributions, a small upgrade choice, and a brief defense celebration. Deeper interactive battles, combat controls, and a large game economy are deferred; later mechanics are not yet specified. Keep the workout logging flow quick and make the game accessible before/after a session.

## Out of scope for the first release

- Deeper game mechanics, including interactive battles and elaborate resource management, are deferred by user choice. Later feature details are undecided.
- A custom Apple Watch companion remains deferred. The initial Watch workflow uses Apple’s Workout app.
- Strava captions, photos, and detailed set/health uploads are excluded from the requested minimal export.
- Other proposed exclusions are listed in the scope-review defaults and remain to be agreed. Architecture selection and application implementation are blocked on confirmation of the consolidated functional scope.
