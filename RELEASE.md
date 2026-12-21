# GymApp release plan

The two acceptance devices are iPhone 16 Pro and iPhone 11. Verify signing, barcode scanning, set entry, permissions, manual sync and Strava file upload on both. See [BUILDING.md](BUILDING.md) for the current installation steps.

The repository includes the SwiftUI project. Use full Xcode with iOS platform support and signing for the two development installs. Check [Xcode requirements](https://developer.apple.com/xcode/system-requirements) on the build Mac.

## Original technology comparison

Cost assumptions below are historical estimates. Verify prices and distribution rules before purchase.

| Option | Development and maintenance | Cost and installation | Security and fit |
| --- | --- | --- | --- |
| SwiftUI and HealthKit with a small managed Postgres backend | One iOS codebase. Native SDK integration for Health and scanning. SQL constraints support workout IDs, two-person membership and immutable sessions. | Supabase Free for early two-person testing. Pro starts at $25/month if an always-available project and automated backups are needed. Apple membership applies to TestFlight. | Invite-only accounts, row policies, separately scoped private nutrition, and owner-only FIT sharing. Keep HealthKit samples on device. |
| SwiftUI and CloudKit sharing | Native client, with iCloud sharing and conflict handling. Manual Strava file sharing works independently of sync. | Less managed database setup. Apple membership applies. | Useful for manually entered shared workout records. HealthKit-derived data stays separate. |
| Cross-platform app with native iOS modules | Adds framework and native dependencies to maintain. Useful if Android becomes a requirement. | Same iOS signing and device distribution. Backend costs depend on the provider. | Native bridge still needs device permission testing. |
| Safari web app | Simple install path. Would need a native iOS component to meet HealthKit requirements. | Hosting costs vary. A native component would still need iOS distribution. | Incomplete fit for the confirmed Apple Health and Watch workflows. |

Recommendation for the first installed release is SwiftUI with HealthKit and VisionKit on the phone, plus Supabase Auth/Postgres for explicitly shared app records only. Start with no paid backend plan. Supabase documents an inactivity pause for its Free plan. Select backup and availability policy before relying on it as the sole record of workout history. [Supabase pricing](https://supabase.com/pricing) · [Row policies](https://supabase.com/docs/guides/database/postgres/row-level-security) · [HealthKit authorization](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data)

One Apple Developer Program membership costs US$99/year. For a future beta, consider a restricted TestFlight group, with each person invited through their own Apple account. TestFlight builds expire after 90 days and external testing may require Apple review. Longer-term installation is a separate distribution choice. Apple’s unlisted App Store route requires approval and anyone with the link can install, so workout access still needs invite-only sign-in. No account setup or purchase has been performed. [Membership](https://developer.apple.com/programs/whats-included/) · [TestFlight](https://developer.apple.com/testflight/) · [Unlisted distribution](https://developer.apple.com/support/unlisted-app-distribution/)

## Implementation order

1. Set up a native iOS project and automated checks. Build the core set logger and workout state. Connect the two invited accounts with separate authentication and test concurrent workout saves.
2. Add the three-day program, anchor coverage, accessory rotation, set history, progressive targets, personal records, in-app benchmark ratings, and shared castle and milestones.
3. Add private nutrition with a food-provider integration, real barcode lookup, serving corrections, custom and recurring meals, and daily target progress. Add opt-in Apple Health sleep and the chosen limits on wellness adjustments.
4. Add permissioned Health export and native Watch workout matching. Offer owner FIT files with duplicate warnings for manual Strava upload. Keep health data, credential handling and export ownership independent from workout logging permissions.
5. Build and verify a signed release. Check both iPhones, one paired with a Watch and one without. Use synthetic accounts in early tests. Switch to the two real accounts only during device acceptance.

## Required before the first installed release

| Flow | Evidence on both device configurations |
| --- | --- |
| Owners and partner logging | Both phones default to the owner. Partner logging is deliberate. Concurrent saves preserve each owner’s records and reject conflict/duplication |
| Routine and progress | Three varied training days cover all five anchors and required movement patterns. Set navigation advances within the same exercise. Overload is based on comparable history. Ratings use a versioned source and supported exercises |
| Nutrition | A real UPC and name lookup resolve the product. A corrected serving scales to weighed grams. A meal edit leaves earlier records and the saved template intact. A scheduled meal counts once after confirmation |
| Health and sleep | Watch workouts and sleep appear only with consent. An existing workout links once. Phone-only workouts save duration with honest energy provenance. A partner cannot write into the wrong Health store |
| Strava and castle | Check one manual owner upload for type, duration, sets and duplicates. Banners unlock once per milestone and planned castle additions appear in place |
| Privacy and recovery | A non-member cannot read or write shared data. A partner cannot read private nutrition or sleep without explicit sharing. Recovery and data export work. Signing keys, credentials and real user records stay outside Git |

The current benchmark candidate includes barbell squat, dips, and pull-ups, subject to verifying the exact variants and load conventions. It has no dumbbell bench press or glute bridge table. Keep those as weekly anchors and support their personal records while resolving external benchmark coverage. Other open implementation decisions include phone-only energy estimation, and the minimum reliability required before sleep or nutrition changes a workout suggestion. These are separate from the selected scope.
