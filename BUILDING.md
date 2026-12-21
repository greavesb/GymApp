# Update, install and connect GymApp

Both phones need iOS 26 or later. Use the Mac with full Xcode and the signing account used for the working installation. The app uses SwiftUI, HealthKit and bundled resources. No external packages, font downloads or Xcode group conversions are needed.

## 1. Preserve the installed app

1. On **each phone that has GymApp**, open Today → gear → Export local records. Save the JSON to a private location outside this repo and verify it exists. It contains personal records. This is a recovery copy. There is no in-app restore button.
2. In the original Xcode project, note the **Team** and **Bundle Identifier** from the GymApp target → Signing & Capabilities. Check for local signing changes before changing checkouts. Preserve both values for an in-place update. Never delete the working app to fix signing.
3. Use the updated checkout. If you are already on `feat/ios/fitness-update` in this working folder, open [GymApp.xcodeproj](GymApp.xcodeproj). On another Mac, use a separate clone so existing local changes stay intact. While the draft is under review, use the branch explicitly.

```sh
git clone --branch feat/ios/fitness-update https://github.com/greavesb/GymApp.git GymApp-update
open GymApp-update/GymApp.xcodeproj
```

After merge use the reviewed main branch. Do not commit local signing details, credentials or real exports.

## 2. Run on the current phone

1. Open full Xcode. Under Xcode → Settings → Apple Accounts sign in with the original signing account. Install the iOS platform component if requested. A command-line-tools installation alone cannot build this project.
2. Select the blue project → TARGETS → GymApp → Signing & Capabilities. Enable automatic signing, choose the original team, match the existing bundle ID exactly and keep HealthKit enabled. If Xcode reports a team, provisioning or entitlement mismatch, resolve that before continuing. An unexpected second icon or empty setup screen means stop and verify the app identity before entering anything.
3. Connect the unlocked phone by cable, trust the Mac, choose the **GymApp** scheme and this physical iPhone in Xcode, then press **⌘R**. Developer Mode can stay enabled. Confirm old history, profiles, any active session, saved meals and targets before first sync.
4. In Food or Sleep, review iOS Health permissions. Sleep, workouts, active energy and heart rate use a common read request. Unavailable results can mean missing samples or permission. Existing diary entries retain their original label values. To correct an empty entry, verify its replacement before removing the old one.

[Apple’s Xcode device guide](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) covers signing and pairing. [Apple’s account guide](https://developer.apple.com/help/account/basics/about-your-developer-account) describes Personal Team limits, including seven-day provisioning. When a local profile expires, rebuild and run with the same identity. Use a team that supports the required capabilities and device registration.

## 3. Install on the partner’s iPhone

Connect the second unlocked iPhone to the same Mac and trust it. Pair in Xcode first if the Developer Mode switch is absent. On the phone choose **Settings → Privacy & Security → Developer Mode**, enable it, restart and confirm. Select that phone in Xcode and run the same target with **⌘R**. Follow any device registration prompts. [Apple’s Developer Mode instructions](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)

On a fresh installation, **Your name** means the owner of that phone. Enter the other person second. The order reverses on the other phone. Keep each phone signed into its own Apple account. Health permissions are per phone. Choose the preferred accent in Today → gear → profile. Each phone can work locally immediately.

## 4. Create one shared household once

Skip database setup if both accounts already belong to the same working GymApp project. Do not create new Auth identities to replace paired ones. Signing out clears the session but leaves the local account binding intact.

For a new setup, one administrator does the following in the [Supabase dashboard](https://supabase.com/dashboard).

1. Create a dedicated project. In SQL Editor run [the workout sync migration](supabase/migrations/202612180001_workout_sync.sql) once. It sets up the tables, constraints, grants and household row policies. A fresh manual setup needs only this file. Leave row security enabled.
2. Under Authentication, enable email/password sign-in and disable **Allow new users to sign up**. Under Users, create or invite **two distinct users**. Each needs a confirmed account and working password before using the app. GymApp has no sign-up or password creation screen. Copy the two Auth user UUIDs from the dashboard. [Supabase Auth settings](https://supabase.com/docs/guides/auth/general-configuration)
3. In the dashboard SQL Editor replace the four placeholders below privately. Use recognizable display names so the pairing confirmation makes sense. Run once. This single statement creates one household and both member rows together. Do not rerun it for the second phone.

```sql
with household as (
  insert into public.gym_households default values returning id
)
insert into public.gym_members (user_id, household_id, slot, display_name)
select person.uid, household.id, person.slot, person.display_name
from household cross join (values
  ('<AUTH_UUID_1>'::uuid, 1, '<DISPLAY_NAME_1>'),
  ('<AUTH_UUID_2>'::uuid, 2, '<DISPLAY_NAME_2>')
) as person(uid, slot, display_name)
returning household_id, slot, display_name;
```

Check for two rows with the same household ID and slots 1 and 2. Slots stay fixed. Each phone determines its owner from the account used at sign-in.

4. In the project Connect dialog or API Keys settings, get the HTTPS project URL ending in `.supabase.co` and the **publishable** key beginning `sb_publishable_`. Use the same pair on both devices. The app rejects legacy anon keys. Keep secret keys, service role keys and database passwords off the phones. [Supabase keys](https://supabase.com/docs/guides/getting-started/api-keys)

## 5. Connect and verify

1. On phone A open **Today → gear → Workout sync**. Enter the project URL without an API path and the publishable key. Use A's invited email and password. Tap **Sign in and sync workouts**. Read both assignments before choosing **Pair and sync**. Cancel if either is wrong. First sync associates existing local records with those accounts and shares finished workouts.
2. Repeat on phone B with B's own email and password. Wait for **Workouts synced**. Tap **Sync workouts** again on A. Verify a known completed workout under Progress for the correct lifter on both phones. Repeat sync and confirm it appears once.
3. For subsequent workouts, tap **Sync workouts** on the recording phone, then on the receiving phone. Sync is manual. Log each person's session on only one phone. Two independently created sessions have different IDs and both will be retained. Finished sets cannot be edited through sync.
4. Only finished workouts, their exercises, sets, timing and session settings travel. Active workouts, profiles, themes, diary, meals, sleep and Health links stay local. Castle attendance is calculated from synced workouts. **Build upgrades on each phone** and configure each local benchmark profile if desired. Upgrade choices and saved banners are local.

If the app reports a missing household, check both user IDs and the matching household ID. If it reports a different paired account, sign back in with the original account on that phone. Keep both installations and exports intact.

## Health and Strava

For a Watch recording, link the matching strength workout in the owner’s summary. Use Save duration only after checking that there is no existing recording. Health reads cannot prove a workout is absent when permission is missing. Exercise credit uses available active energy for Health workouts ending on the diary day. The overlap rule prefers non-Strava records at 60% of the shorter time span. This is a heuristic. Enable credit only for maintenance estimates that exclude exercise. [HealthKit authorization](https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data)

For optional manual Strava upload, open a finished owner workout under Progress → Workout history. Tap **Save or share FIT file → Save to Files**. Confirm the intended account and check for an existing Watch import before choosing the saved file at [Strava upload](https://www.strava.com/upload/select). Use a desktop browser if needed. FIT contains timing, exercise categories, reps and loads. Individual set times indicate order only. No Garmin hardware, account or runtime integration is used. [Strava accepts FIT uploads](https://support.strava.com/en-us/articles/15402066-how-do-i-get-my-activities-to-strava). Check activity type, duration and set presentation on the first real upload. GymApp cannot verify or undo manual uploads.

**Existing API deployments only.** After both phones move off the old build, review and reconcile old exports first. Retire the old function with `supabase functions delete gym-strava --project-ref <PROJECT_REF>` and remove its dedicated STRAVA_ secrets. Review [the retirement migration](supabase/migrations/202612210001_drop_strava.sql) before applying it. It permanently drops the former token, authorization state and export history tables. It leaves household workouts intact. No backend changes are required to try the new app locally.

## Developer checks

```sh
swiftc -D EXTENDED GymApp/Training.swift GymApp/Store.swift GymApp/NutritionModels.swift \
  GymApp/WorkoutFile.swift GymApp/WorkoutSync.swift GymApp/ProgressCastle.swift \
  GymApp/CastleSnapshot.swift tests/DomainSmoke.swift -o /tmp/gymapp-smoke && /tmp/gymapp-smoke
xcodebuild -project GymApp.xcodeproj -target GymApp -sdk iphonesimulator -quiet build
```

On both phones check light/dark, largest text, VoiceOver, Reduce Motion, background and foreground, Health read denial, camera, owner-only exports and a round trip in each direction. Check a packaged liquid and a kJ-only label against the product. Food lookup uses Open Food Facts. Set the public catalog contact via GYMAPP_CATALOG_CONTACT before distribution. Benchmark ratings remain limited to supported comparison groups.
