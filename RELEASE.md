# GymApp release plan

Erin’s iPhone 16 Pro and Ben’s iPhone 11 are the two acceptance devices. Both are reported on iOS 27.2.1. Apple lists both models as compatible with iOS 27. The on-device build must be verified on both phones, including barcode scanning, set entry, permissions, and Safari/Strava authorization return. [Apple compatibility guide](https://support.apple.com/guide/iphone/iphone-models-compatible-with-ios-27-iphe3fa5df43/27/ios/27)

The current repository contains product documents and benchmark data. The interactive design is a separate mockup. This Mac has the Swift compiler and Apple Command Line Tools installed. The iPhone SDK is absent. The installed macOS 26.7.3 meets Apple’s macOS 26.6 minimum for Xcode 27.2. A full Xcode installation and iOS signing are needed to produce the device build. [Xcode requirements](https://developer.apple.com/xcode/system-requirements)

## Proposed stack

| Option | Development and maintenance | Cost and installation | Security and fit |
| --- | --- | --- | --- |
| SwiftUI and HealthKit with a small managed Postgres backend | One iOS codebase. Native SDK integration for Health and scanning. SQL constraints support workout IDs, two-person membership, and export tracking. | Supabase Free for early two-person testing. Pro starts at $25/month if an always-available project and automated backups are needed. Apple membership applies to TestFlight. | Invite-only accounts, row policies, separately scoped private nutrition, and a server endpoint for Strava/food credentials. Keep HealthKit samples on device. |
| SwiftUI and CloudKit sharing | Native client, with iCloud sharing and conflict handling. Strava and food lookup still need a way to protect server credentials. | Less managed database setup. Apple membership applies. | Useful for manually entered shared workout records. HealthKit-derived data stays separate. |
| Cross-platform app with native iOS modules | Adds framework and native dependencies to maintain. Useful if Android becomes a requirement. | Same iOS signing and device distribution. Backend costs depend on the provider. | Native bridge still needs device permission testing. |
| Safari web app | Simple install path. Would need a native iOS component to meet HealthKit requirements. | Hosting costs vary. A native component would still need iOS distribution. | Incomplete fit for the confirmed Apple Health and Watch workflows. |

Recommendation for the first installed release is SwiftUI with HealthKit and VisionKit on the phone, plus Supabase Auth/Postgres for explicitly shared app records and protected integration endpoints. Start with no paid backend plan. Supabase documents an inactivity pause for its Free plan. Select backup and availability policy before relying on it as the sole record of workout history. [Supabase pricing](https://supabase.com/pricing) · [Row policies](https://supabase.com/docs/guides/database/postgres/row-level-security) · [HealthKit authorization](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data)

One Apple Developer Program membership costs US$99/year. Use a restricted TestFlight group for the first real build, with each person invited through their own Apple account. TestFlight builds expire after 90 days and external testing may require Apple review. Longer-term installation is a separate distribution choice. Apple’s unlisted App Store route requires approval and anyone with the link can install, so workout access still needs invite-only sign-in. No account setup or purchase has been performed. [Membership](https://developer.apple.com/programs/whats-included/) · [TestFlight](https://developer.apple.com/testflight/) · [Unlisted distribution](https://developer.apple.com/support/unlisted-app-distribution/)

## Implementation order

1. Set up a native iOS project and automated checks. Build the core set logger and workout state. Connect the two invited accounts with separate authentication and test concurrent workout saves.
2. Add the three-day program, anchor coverage, accessory rotation, set history, progressive targets, personal records, in-app benchmark ratings, and shared castle and milestones.
3. Add private nutrition with a food-provider integration, real barcode lookup, serving corrections, custom and recurring meals, and daily target progress. Add opt-in Apple Health sleep and the chosen limits on wellness adjustments.
4. Add permissioned Health export and native Watch workout matching. Add minimal Strava publishing with per-person OAuth and duplicate protection. Keep health data, credential handling and export ownership independent from workout logging permissions.
5. Build and verify a signed release. Check both iPhones, with Erin’s Watch paired and Ben’s phone tested without a Watch. Use synthetic accounts in early tests. Switch to the two real accounts only during device acceptance.

## Required before the first installed release

| Flow | Evidence on both device configurations |
| --- | --- |
| Owners and partner logging | Both phones default to the owner. Partner logging is deliberate. Concurrent saves preserve each owner’s records and reject conflict/duplication |
| Routine and progress | Three varied training days cover all five anchors and required movement patterns. Set navigation advances within the same exercise. Overload is based on comparable history. Ratings use a versioned source and supported exercises |
| Nutrition | A real UPC and name lookup resolve the product. A corrected serving scales to weighed grams. A meal edit leaves earlier records and the saved template intact. A scheduled meal counts once after confirmation |
| Health and sleep | Watch workouts and sleep appear only with consent. An existing workout links once. Phone-only workouts save duration with honest energy provenance. A partner cannot write into the wrong Health store |
| Strava and castle | An explicitly exported session reaches the intended account once with title, start and duration. Banners unlock once per milestone and planned castle additions appear in place |
| Privacy and recovery | A non-member cannot read or write shared data. A partner cannot read private nutrition or sleep without explicit sharing. Recovery and data export work. Signing keys, credentials and real user records stay outside Git |

The current benchmark candidate includes barbell squat, dips, and pull-ups, subject to verifying the exact variants and load conventions. It has no dumbbell bench press or glute bridge table. Keep those as weekly anchors and support their personal records while resolving external benchmark coverage. Other open implementation decisions include phone-only energy estimation, and the minimum reliability required before sleep or nutrition changes a workout suggestion. These are separate from the selected scope.
