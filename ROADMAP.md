# Roadmap and handoff

| ID | Work | Status | Owner / branch | Dependency |
| --- | --- | --- | --- | --- |
| P0 | Establish collaboration documents | Prepared; pending review/merge | Initial Codex session / docs/collaboration-framework | None |
| P1 | Review consolidated first-release requirements and proposed behavior defaults | Ready for user review | Both collaborators / unassigned | P0 |
| P1a | Review in-app benchmark coverage and achievement rules | Partial candidate imported; broader coverage and tier rules open | Both collaborators | BENCH-001, BENCH-003 |
| P1b | Review minimal screens, workout program, and integrations | Design proposal prepared | Both collaborators | DESIGN.md; UX-001, PLAN-001–003, EXPORT-001, HEALTH-001–003 |
| P2 | Compare technology and installation options | Recommendation prepared in RELEASE.md | Both collaborators | Confirm stack and operating costs |
| P3 | Approve architecture and implementation plan | Blocked | Both collaborators | P2 |
| P4 | Implement native app | Core flows implemented. Release and integration work remains | Initial Codex session / docs/collaboration-framework | BUILDING.md |
| P5 | Validate privacy, recovery, installation, and first-release behavior | Planned | Unassigned | Agreed implementation scope |
| P8 | Optional nutrition, sleep and workout inputs | Requested for current scope. Diary, targets and meals prototyped. Live data pending | Unassigned | NUTR-001–005, FUTURE-001, FUTURE-002, WELL-001 |
| P9 | Custom Watch companion | Deferred; use Apple Workout initially | Unassigned | HEALTH-002 |
| P6 | Explore deeper castle/game mechanics | Deferred until after first release | Unassigned | First-release experience and user feedback |
| P7 | Implement automatic exercise levels and achievements | Required first-release direction; implementation blocked on scope/architecture | Unassigned | P1a, P3; BENCH-001, BENCH-003 |

## P10 — iOS fitness update

The iOS contributor owns \`feat/ios/fitness-update\` from 0806bb8. [Draft PR #1](https://github.com/greavesb/GymApp/pull/1) coordinates this update and review. Implementation is ready for iOS build and device acceptance. The historical handoff below describes a different build environment.

- [x] Recorded current scope and navigation, keeping the collaboration and data safeguards.
- [x] Updated catalog units, kJ fallback, FIT sharing, token refresh, accents, Montserrat, personal tabs, automatic Health reads, percentage macros and eight nutrient rules.
- [x] Added active workout changes, daily charts, first-sync confirmation, castle snapshot, milestone panel and trophy room. Used the isometric Canvas fallback with motion and Reduce Motion support. The two supplied screenshots and written plan were available. The separate castle brief, barcode examples and RealityKit proof were unavailable.
- [x] Validated Swift syntax, project registrations, plist formats, whitespace, domain checks, decoding a synthetic 0806bb8 save and sync payload round-trip. FIT integrity, all three sets and 40-minute strength timing decoded correctly in an independent local SDK check. A temporary macOS adaptation type-checked common SwiftUI and Health code without the iPhone camera, UIKit styling and iOS-only modifiers. Offscreen previews showed geometry, with unsupported native controls omitted or represented by placeholders.
- [ ] Full Xcode is absent here. The simulator build command stopped at xcode-select. On the signing Mac, back up each existing install, run the simulator build in BUILDING.md and check both physical phones with the original app identity. Test largest text, VoiceOver, Reduce Motion, appearance, camera, real food lookup and Health permissions.
- [ ] Follow BUILDING.md for one household and two test accounts. Verify repeat sync in both directions and owner-only Health and FIT sharing. Check one real Strava upload for type, duration and set visibility. No backend data, secrets or deployments were changed. Review retirement of any old export service separately. Request collaborator review before merging.

## Previous handoff — 2026-12-18

Prepared the six collaboration documents and baseline ignore rules. No app code or technology selection. Initial repository contained only README.md and was clean on main. Documentation is pending review; no remote settings have been changed. Repository privacy, branch protection, and automated secret scanning remain unverified/unconfigured.

Validation: documentation links and whitespace checked locally; no application tests exist. Changes remain uncommitted.

Confirmed in discussion: target iPhone use, allow shared records and result entry for both people from either phone, use pounds, and do not require offline operation. Product direction: three gym visits per person per week, with solo visits counting for the attendee; individual lifting personal bests in weight/reps; and suggested routines that users can adapt. Generally share exercises with individual targets, allow differing muscle-group emphases, and support substitutions when equipment is occupied. Workouts should target roughly 40 minutes, suggest individual sets/reps/weights from history with overrides, and include exercise pictures or links. The user selected a lightweight shared castle with simple upgrades and a weekly defense celebration for the first release; deeper game mechanics are deferred. Available equipment includes machines, dumbbells, barbells, and cables. Visit completion/week boundaries, progression rules, substitution details, personal-best comparisons, and detailed game reward rules remain open. REQUIREMENTS.md now contains a consolidated draft first-release checklist and draft acceptance examples; full scope approval is still pending. Latest instruction: the user rejects external links and requires in-app benchmark-driven achievements. A FitnessVolt candidate snapshot now contains 14 exercises, 28 responses, 266 comparison groups, and 2,054 thresholds in pounds. Import validation passed. Broader machine/cable/dumbbell coverage, cohort suitability, tier mapping, and image sourcing remain unresolved. See data/benchmarks/fitnessvolt/README.md; do not treat the candidate as a finalized rating model. JustGains samples are local research only, not repository data.

Latest design direction: clean/minimal interface; proposed Today/Progress/Castle tabs; preferred upper/lower/full-body week with five required weekly exercises and expanded equipment. Strava exports only activity/duration with required title/start metadata. Apple Health must handle correct-person writes and calorie provenance. The user confirmed starting workouts in Apple’s Watch app for the first version; link those sessions without duplicates. Sleep and nutrition are current opt-in requirements. Food entry uses barcode lookup or name search. Wellness inputs inform adjustable workout suggestions. DESIGN.md contains current official integration sources, including Strava app-registration requirements. No accounts connected, permissions granted, or real exports performed. Mockup weights, calories, and tiers are synthetic.

Latest revision defaults each phone to its owner, adds set-by-set logging, rotates accessories around the weekly anchors, proposes progressive overload, and displays castle additions and banners in place. DESIGN.md covers the revised prototype and programming rules.

Nutrition now includes four diary groups, serving verification, gram portions, named editable meal templates, daily schedule confirmation, and customized calorie and macro targets. The mockup tests these flows with synthetic values. Verify product matches in the target grocery market and choose the energy source and deduplication behavior before connecting live food or Health data.

Next step: review DESIGN.md and the benchmark candidate and resolve missing exercise coverage, comparison population, and achievement-tier mapping alongside the consolidated checklist and proposed behavior defaults in REQUIREMENTS.md. Gather budget, installation preferences, and supported iOS versions for technology evaluation. After functional scope is confirmed, compare options using current official information, agree on architecture, and turn the plan into owned tasks. P1 remains open until the user reviews the proposed defaults.

Collaboration setup remains local and uncommitted on docs/collaboration-framework. Before parallel implementation, finish the documentation review/PR, verify repository privacy and branch controls, and establish secret scanning with the selected tooling. No remote actions have been taken.

The collaborators asked for the full installable app and supplied the acceptance devices. RELEASE.md records the stack recommendation, signing prerequisites, and device acceptance. Xcode 27.3 is installed. Native SwiftUI application source, Xcode project, runtime setup documentation, and backend migrations and function are now in the repository. Apple signing, physical phone acceptance, and the shared service deployment remain open.

Native build validation: Xcode 27.3 compiled the project for generic iPhone hardware and an iOS 27.3 simulator. The simulator launched setup and loaded Today from a synthetic profile. Domain checks passed for local save and resume, meal deduplication, weekly exercise coverage, progression, and nutrition calculations. No physical phones or signing identity were detected. Supabase and Strava deployment, live product validation, Apple Health and camera device tests, and both-phone installation remain pending.

## Task handoff template

Task ID and goal; owner and branch/PR; status; touched/shared files; completed work; validation and results; unresolved decisions; blockers/dependencies; next concrete action.
