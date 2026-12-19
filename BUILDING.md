# Build and run GymApp

Open `GymApp.xcodeproj` at the root of the GymApp repository. Choose the GymApp scheme and an iPhone simulator, then press Run. The project uses native SwiftUI, iOS 26 or later, and no third-party iOS packages.

## Physical devices

1. Sign in to Xcode with an Apple account that can sign the app and provision HealthKit.
2. In the GymApp target’s Signing & Capabilities tab, select your team and create a unique bundle identifier if needed. Keep automatic signing enabled.
3. Connect and trust one iPhone, choose it as the destination, and follow Xcode’s Developer Mode and device registration prompts. Run, then repeat with the other phone.
4. On each phone, enter its owner first and its partner second. Test Apple Health and camera permissions on the physical devices.

A simulator and unsigned device build do not produce an installable TestFlight release. TestFlight needs signing, an App Store Connect app, the appropriate Apple membership, and actual device checks. [Apple device setup](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)

## Running without a backend

Individual workout logging, schedules, nutrition targets, and progress work using local records. The two lifter profiles on a phone are separate. Completed workouts, schedules, settings, and food entries persist locally. Export your records from Settings when you want a copy.

Food search and barcode lookup use Open Food Facts over HTTPS. The app also permits manual entry from a label. Configure the app’s public catalog contact in the `GYMAPP_CATALOG_CONTACT` build setting before distribution. The coverage and correctness of branded data vary by market. Review the matched product and the label before logging.

HealthKit reads available sleep and links existing Watch strength workouts. For a phone-only workout, choose Save Duration after checking there is no Watch copy. Calories appear only when measured or estimated records already exist in Apple Health. An unverified phone-based calorie calculator is omitted. Linked workout energy can be added to calorie goals explicitly when the baseline excludes it.

## Enable shared workout records

Use an organization and Supabase project you administer. Review and apply the two SQL migrations in `supabase/migrations`. In Supabase Auth, disable open registration and create two invited accounts. Add a single household with two membership rows. The corresponding Auth user IDs go into `gym_members.user_id`, the same household UUID into both `household_id` values, and slots 1 and 2 into `slot`. Use real account values only in the live admin console.

Open Settings → Workout Sync on each phone. Enter the project URL and its **publishable** key. Sign in with the correct invited account. The first sync maps the two local lifters to the two authenticated household members. Confirm profile ordering before signing in. Finished workout records are inserted once per ID. Tap Sync Workouts on each device to pull or send updates. Existing completed rows are immutable in this version; a production correction and delete policy is still needed. The app does not send nutrition records, benchmark profiles, workout links to Health, or Health samples to Supabase.

## Enable Strava

Register a Strava API application, set its callback domain to the Supabase project host, and check that both athletes can authorize it. Configure STRAVA_CLIENT_ID and STRAVA_CLIENT_SECRET as Edge Function secrets. Deploy `gym-strava` from the supplied Supabase source. The callback is `https://<project>.supabase.co/functions/v1/gym-strava/callback`. The callback route validates a short-lived OAuth state. The authenticated routes validate the account with Supabase. Strava access and refresh tokens stay in service-only tables. Standard Supabase platform secrets are consumed in the function and must never enter the app.

In a finished owner workout, tap Connect Strava and authorize that owner’s account, then tap Export Weight Training. The service checks workout ownership and posts the neutral title, start and duration. If the service cannot confirm that a request succeeded, it blocks automatic re-export. Check the activity in Strava and have the project administrator reconcile the export record before clearing it. The function, permissions, and duplicate paths must be tested with configured test accounts before release. Configure Strava deauthorization handling before distribution. [Strava API setup](https://developers.strava.com/docs/getting-started/)

## Current scope limits

- Strength ratings currently use supported FitnessVolt gym cohorts. GymApp’s five tier names map to the 10th, 25th, 50th, 75th, and 95th percentile thresholds for comparable sets. Unsupported exercises still have personal records. Dumbbell bench press, glute bridge, and assisted/bodyweight variants need verified comparison data and load conventions.
- Some exercise references, detailed castle artwork, automatic background sync, and release-grade data correction and recovery remain open.
- This project contains only source and public benchmark data. Store credentials, certificates, exports, and all personal data outside Git.
