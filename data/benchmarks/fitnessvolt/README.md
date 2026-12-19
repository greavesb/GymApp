# In-app benchmark candidate

Research snapshot: 2026-12-18. This is a data preparation deliverable, not application code or a technology selection.

Imported: **14 exercises, 28 exercise/sex responses, 266 comparison groups, and 2,054 percentile thresholds**, in pounds. The SQLite database is a standalone review artifact; JSON/CSV can be imported into whichever app storage is selected later.

## Attribution and license

[Powered by FitnessVolt](https://fitnessvolt.com/strength-standards/strength-data/). Data license: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Keep visible attribution with displayed data, retain the source and license, and identify adaptations. Underlying populations are labeled OpenPowerlifting competition results and Symmetric Strength self-reports. [Public API documentation](https://fitnessvolt.com/strength-standards/strength-data/).

Changes: combined the public API responses and flattened their percentile tables into CSV/SQLite. Numeric thresholds were not changed. No level names or game rewards were assigned. No illustrations or personal user records are included.

## Files

- `fitnessvolt-percentiles.json`: combined responses, provenance, source metadata, attribution, and limitations.
- `fitnessvolt-percentiles.csv`: one row per exercise, sex, population, weight class, and percentile.
- `coverage.csv`: available comparison groups by exercise/sex.
- `validation.json`: counts, completeness, and JSON SHA-256 digest.
- `benchmark-candidate.sqlite`: review database with `thresholds` and `provenance` tables (provided in the chat outputs).

## Coverage

Back squat, bench press, deadlift, front squat, sumo deadlift, power clean, incline bench press, overhead press, push press, snatch press, dip, chin-up, pull-up, and Pendlay row.

This snapshot does not cover the full range of machine, cable, or dumbbell exercises requested. Preserve that gap explicitly; do not infer equivalent weights from a different exercise.

## Source findings

The FitnessVolt API exposes aggregate percentile tables. Its much broader website also has model-based level tables; those are a separate product of its methodology and were not imported. [Methodology](https://fitnessvolt.com/strength-standards/methodology/).

JustGains is a possible broader source for cached in-app comparisons. Its published integration rules require its logo and source labeling, server-side caching, and prohibit republishing raw responses as a dataset. Its samples remain in local research storage, not this deliverable or Git. [Integration documentation](https://theflexicon.com/flexicon/data).

Direct checks found small all-age comparison groups: sampled dumbbell, cable, and leg-press cohorts ranged from 5 to 33 people per sex; the sampled hip-thrust response had no one-rep-max table. Its API-provided `/license` URL returned HTTP 404. Confirm applicable app/storage rights and choose a minimum cohort size before relying on this candidate. These are observed limitations, not a conclusion that all its data is unusable.

## Proposed achievement behavior — for review

1. Evaluate logged sets against the correct exercise and comparison group inside GymApp.
2. Show a current exercise tier and the next threshold; keep source-derived percentiles distinct from GymApp's chosen level names. The mapping to Beginner/Novice/Intermediate/Advanced/Elite is not yet selected.
3. On the first qualifying tier crossing, unlock a permanent castle banner or trophy for that person and exercise. Both partners can see it. Ordinary attendance still builds the castle.
4. Do not award duplicate rewards for repeated saves or refreshes. Define correction and dataset-version rules before implementation.
5. Keep competition and self-reported populations separate. Select a comparison population explicitly; never silently substitute one for the other.
6. For unsupported exercises, either obtain suitable reusable benchmarks or review independently authored provisional targets. Clearly label provisional targets; do not present them as measured population rankings or copy another provider's restricted tables.

Before activating ratings, decide profile inputs, weight-class boundaries/interpolation, estimation rules, bodyweight-exercise load conventions, minimum sample sizes, and tier mapping. The database includes source labels rather than guessing these decisions.

## Verification

Fetched every listed exercise for male/female in pounds; 28 of 28 responses succeeded. Checked required units, unique records, positive cohort sizes, nonnegative monotonic percentile thresholds, and SQLite integrity/row count. This validates the import, not the statistical accuracy of the provider's values. No application behavior has been implemented or tested.
