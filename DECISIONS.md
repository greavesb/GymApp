# Decision log

Use stable IDs. Each technology decision should include status, context, alternatives, rationale, consequences, and approval. Supersede old decisions explicitly rather than erasing them.

## D-001 — Requirements before architecture

Date: 2026-12-18. Status: accepted by initial user request.

Establish functional requirements before selecting architecture or writing application code. This prevents infrastructure choices from defining the product prematurely. Consequence: stack and hosting/distribution choices remain open.

## D-002 — Repository as shared context

Date: 2026-12-18. Status: accepted by initial user request.

Maintain README.md, AGENTS.md, REQUIREMENTS.md, ROADMAP.md, DECISIONS.md, and CHANGELOG.md so either collaborator's conversation can resume work. Update them alongside relevant changes. Alternative: relying on separate chat histories; this would leave collaborators without shared context.

## D-003 — Independent task branches and review

Date: 2026-12-18. Status: proposed workflow, pending collaborator review.

Use independent clones/checkouts, small task branches, explicit ownership, and review by the other collaborator before merging. This reduces interference while preserving reviewable history. Alternatives include direct main edits or one shared working directory; both increase collision risk. Consequence: coordinate shared-file changes and configure repository protections separately.

## D-004 — Shared consistency and individual lifting progress

Date: 2026-12-18. Status: product direction confirmed by user; detailed scope pending.

Support a three-times-weekly gym goal and encourage personal bests for each person in lift weight or repetitions. Guided routines and instruction are desired, inspired by the structure the user described in Runna. Track requirements under GOAL-001, PROG-001, and GUIDE-001.

Rationale: combine a shared attendance goal with individual progress and clear workout structure. Consequence: define visit counting, routine source, and individual progression rules before comparing technologies. No specific coaching algorithm, AI service, or Runna feature set has been selected. Alternatives for routine selection and progression remain open.

## D-005 — Flexible suggested routines and per-person weekly attendance

Date: 2026-12-18. Status: direction confirmed by user; detailed behavior pending. Refines D-004.

Count three visits per person each week, including solo visits. Suggest workouts while allowing users to choose other exercises, particularly when equipment is occupied. Generally share exercises but allow different muscle-group emphases and individual weight/repetition targets. Track under GOAL-001, GUIDE-001, FLEX-001, and ROUTINE-001.

Rationale: support training together without requiring identical sessions or preventing independent attendance. Alternatives of joint-only attendance and mandatory identical routines do not match the stated needs. Consequence: distinguish each person's actual exercises/results from the suggested routine. Automatic alternative suggestions and progression algorithms are still undecided.

## D-006 — Workout guidance and cooperative game direction

Date: 2026-12-18. Status: user confirmed the guidance requirements and requested gamification; castle mechanics remain proposed.

Target approximately 40-minute workouts. Suggest individual sets, reps, and weights based on previous results, with user overrides. Provide exercise pictures or links. Explore a shared castle-building/defense theme for cooperative gamification. See SESSION-001, PROG-002, MEDIA-001, and GAME-001.

Rationale: provide useful guidance during a short workout and make shared progress engaging. Consequence: clarify initial/progression targets, equipment, image sourcing, and the minimum game experience before architecture selection. Alternatives for game depth include a progress visualization or an interactive building/defense game; no choice is final. The proposed attendance contributions, upgrades, defense scenes, and personal-best trophies in REQUIREMENTS.md are discussion material only.

## D-007 — Lightweight castle first; full gym equipment available

Date: 2026-12-18. Status: confirmed by user. Resolves the game-depth choice left open in D-006.

Start with the lightweight shared castle experience: visible growth, simple upgrade choices, and a weekly defense celebration. Add deeper game mechanics later. Suggested routines may use machines, dumbbells, barbells, and cables. See GAME-001, GAME-002, and EQUIP-001.

Rationale: user selected the lightweight starting point and confirmed available equipment. Alternative: a more interactive building/battle game at launch; deferred. Consequence: include the small castle experience in the first-release checklist and put expanded gameplay on the later roadmap. Reward tuning and exercise-catalog details remain open; this does not approve the whole application scope or select architecture.

## D-008 — Either-phone logging and pounds

Date: 2026-12-18. Status: confirmed by user.

Either phone can enter workout results for both people; use pounds. Each result belongs to the person who performed it. See SHARE-001, LOG-001, and UNIT-001. Consequence: clarify the active lifter in logging and define concurrent entry/correction behavior. Existing-record edit/delete permissions remain open.

## D-009 — Exercise benchmarks requested; source unresolved

Date: 2026-12-18. Status: requirement requested; import not performed; fallback pending user choice.

The user requested Strength Level-based exercise classifications and pictures. Record this as BENCH-001 rather than assuming a reusable dataset exists. The source's stated copying restrictions and separate image licensing are documented with links in REQUIREMENTS.md.

Alternatives: external exercise-page links, a licensed integration, or independently sourced benchmarks. No alternative has been approved. Consequence: resolve source access and comparison inputs before promising automatic ratings across all exercises. No app code, scraping pipeline, data download, image copy, purchase, or outreach was performed.

## D-010 — External standards links for launch; automatic levels later

Date: 2026-12-18. Status: superseded by D-011. This historical entry does not represent the latest user instruction.

Use external exercise-standard links in the first version (BENCH-002). Defer automatic in-app levels (BENCH-001) until a suitable reusable data source is found. Alternative: make automatic ratings a launch requirement; the user chose to defer them. Consequence: dataset licensing and rating-profile inputs no longer block first-release scope. No data or image imports are needed for the selected link approach.

## D-011 — In-app benchmarks must drive achievements

Date: 2026-12-18. Status: confirmed by latest user instruction; supersedes D-010 and rejects BENCH-002.

External links do not meet the user's goal. Build/use a benchmark database or integrate suitable external data so exercise levels motivate achievements inside GymApp. This is a required product direction, not a later-only feature. Data preparation is authorized while architecture and application code remain pending scope approval.

Research outcome: imported FitnessVolt's public aggregate API tables as a candidate, with source/licensing metadata and validation. Fourteen exercises are covered; additional gym exercises need further sourcing or independently authored, clearly labeled provisional targets. JustGains is an evaluated broader candidate with small sampled cohorts and storage/attribution constraints; no production integration has been selected. See the benchmark README for evidence and the proposed trophy behavior.

Alternatives: external links (rejected), copied Strength Level tables (not selected), independently developed benchmarks, and reusable provider data. Consequence: finalize coverage, comparison inputs, level mapping, and achievement rules before implementing ratings. Data-source selection does not select the app architecture.

## D-012 — Minimal interface and balanced weekly training

Date: 2026-12-18. Status: user requirements recorded; screen design and detailed programming proposed.

Require a clean, aesthetic, minimalist interface. Use the requested upper/lower/full-body weekly direction, balanced muscle coverage, and five weekly anchors: squat, dumbbell bench press, pull-ups, triceps dips, and glute bridge. Expanded equipment is recorded under EQUIP-001. DESIGN.md proposes Today/Progress/Castle navigation and a draft program; these are reviewable designs, not application code or prescribed personal loads.

## D-013 — Simple Strava export and owner-specific Apple Health

Date: 2026-12-18. Status: integration goals confirmed; implementation and estimator pending.

Export a minimal weight-training activity and duration to Strava after logging. Support Health workout duration and active energy, with correct-person attribution and no duplicate workouts. User confirmed that the Watch wearer will start Apple's Workout app initially; GymApp links its workout. A custom Watch companion is deferred. The phone-only user requires a separately validated calorie-estimation approach; no heart rate is assumed.

Rationale: preserve a simple finish flow and use the existing Watch recorder. Consequence: compare technologies with native HealthKit access, verify Strava account setup, define export ownership and duplicate handling, and validate both device configurations. See DESIGN.md for official-source findings. This is not architecture selection or authorization to post a real workout during design.

## D-014 — Nutrition and sleep later, optional per person

Date: 2026-12-18. Status: superseded by D-015.

Keep sleep and nutrition out of launch navigation. Future nutrition should be ad-free, support food lookup, weighed grams, reviewed nutrition-label scanning, and macro/micronutrient tracking. Future sleep can read available Watch sleep through Health with separate permission. No vendor, nutrition database, Cronometer integration, or recognition system is selected. Opt-in is per person.

## D-015 — Individual workout flow, varied programming, and wellness inputs

Date: 2026-12-18. Status: user direction confirmed. Detailed rules in DESIGN.md are proposed.

Start on the owner’s profile on each phone. Preserve explicit partner logging and advance sets within each exercise. Keep the five anchors weekly, rotate accessories as often as week to week, and use workout history and progressive overload for targets. Use plain interface copy and put earned banners on the actual castle. Show planned structures where they will be built and list upcoming milestone gaps.

Include optional Apple Health sleep and food lookup by barcode or name in the current scope. Use wellness inputs to inform workout suggestions, with explainable adjustment and override behavior proposed. This supersedes D-014’s deferred scope and printed-label scanning concept. The revised demo simulates integrations and exercise values.

## D-016 — Nutrition diary, personal targets, and scheduled meals

Date: 2026-12-18. Status: user requirements confirmed. Source and implementation pending.

Use Breakfast, Lunch, Dinner, and Snacks. Verify per-serving values against the label and log portions in grams. Saved meals support custom ingredients and quantities on each re-log. Scheduled meals appear as pending and count only after the user confirms them. Support configurable daily calorie and macro targets with exercise credit available only when the base estimate excludes that activity. Cronometer informs the workflow. The design is original. See NUTR-001–005 and DESIGN.md.

## D-017 — Native release recommendation

Status: Proposed. Both iPhone models and OS versions have been provided. See RELEASE.md for the proposed SwiftUI, HealthKit, and Supabase stack and restricted TestFlight delivery. App signing and full Xcode availability must be established. The user requested the full app. Earlier mockups are design references.

## D-018 — Native implementation

The user installed Xcode and asked to build the full app. Proceeded with the native SwiftUI and HealthKit recommendation. Supabase is configurable in the app and is not activated by default. Finished-session sync and Strava require project configuration. No paid services or external accounts were created.

## Pending technology decision

Stack recommendation is documented in D-017. Provider activation, costs, and signing remain pending.

## D-019 — Requested iOS revision

Status is requested for the existing native app. This supersedes D-013 and the direct Strava portion of D-018. Use manual owner FIT sharing to remove the server credential dependency and include sets. The owner checks the destination account and existing imports. The app cannot deduplicate a manual upload. Supabase remains optional for finished workouts. Ask for confirmation before binding local lifters because signing out cannot reverse an incorrect pairing.

The new five-tab design supersedes the three-tab proposal in D-012. Use separate owner views for automatic authorized Health reads, percentage targets and private food tracking. Prefer non-Strava copies for substantial workout overlap. The heuristic can merge genuinely concurrent activities. Local measurements and settings stay on the device.

## D-020 — Castle rendering

Status is the plan’s conditional fallback, pending iPhone review. The requested RealityKit option requires a verified transparent scene and tracking pins. This checkout lacks an iOS SDK for that proof. Use a SwiftUI Canvas with a common isometric projection for geometry and controls. It supports motion and static rendering without an imported model. Revisit true 3D only after testing both prerequisites. Use the existing weekly thresholds and nine trophies from the update plan where the mockups differ.
