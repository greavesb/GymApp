import Foundation
import HealthKit
import SwiftUI

@MainActor
struct HealthBridge {
    private let store = HKHealthStore()
    private let energy = HKQuantityType(.activeEnergyBurned)
    private let heart = HKQuantityType(.heartRate)
    private let sleep = HKCategoryType(.sleepAnalysis)
    private var workoutType: HKWorkoutType { HKObjectType.workoutType() }

    enum Problem: LocalizedError {
        case unavailable, writeDenied, unfinished, ambiguous, noMatch, existing
        var errorDescription: String? {
            switch self {
            case .unavailable: "Apple Health is unavailable on this device."
            case .writeDenied: "Allow workout writes in Apple Health settings."
            case .unfinished: "Finish the workout first."
            case .ambiguous: "More than one strength workout matches this time. Check Apple Health before exporting."
            case .noMatch: "No matching strength workout is available. Check Watch sync and Health permissions."
            case .existing: "A strength workout already exists at this time. Link it instead."
            }
        }
    }
    private func requireHealth() throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw Problem.unavailable }
    }
    func matching(_ workout: Workout) async throws -> HKWorkout? {
        let matches = try await overlapping(workout)
        guard matches.count <= 1 else { throw Problem.ambiguous }
        return matches.first
    }
    private func overlapping(_ workout: Workout) async throws -> [HKWorkout] {
        guard let end = workout.finished else { throw Problem.unfinished }
        let bounds = HKQuery.predicateForSamples(withStart: workout.started.addingTimeInterval(-600),
                                                 end: end.addingTimeInterval(600), options: [.strictStartDate])
        let results = try await HKSampleQueryDescriptor(predicates:[.workout(bounds)], sortDescriptors: []).result(for:store)
        return results.filter { candidate in
            guard candidate.workoutActivityType == .traditionalStrengthTraining ||
                  candidate.workoutActivityType == .functionalStrengthTraining else { return false }
            let overlap = min(candidate.endDate, end).timeIntervalSince(max(candidate.startDate, workout.started))
            return overlap >= max(60, min(workout.duration, candidate.duration) * 0.60)
        }
    }
    func link(_ workout: Workout) async throws -> HKWorkout {
        try await requestReadAccess()
        guard let existing = try await matching(workout) else { throw Problem.noMatch }
        return existing
    }
    func write(_ workout: Workout) async throws -> HKWorkout {
        try requireHealth()
        guard let end = workout.finished else { throw Problem.unfinished }
        try await store.requestAuthorization(toShare: [workoutType], read: [workoutType])
        guard store.authorizationStatus(for: workoutType) == .sharingAuthorized else { throw Problem.writeDenied }
        let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier,
                                                    allowedValues: [workout.id.uuidString])
        if let existing = try await HKSampleQueryDescriptor(predicates:[.workout(predicate)], sortDescriptors: [], limit: 1)
            .result(for: store).first { return existing }
        guard try await matching(workout) == nil else { throw Problem.existing }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: nil)
        try await builder.beginCollection(at: workout.started)
        try await builder.addMetadata([HKMetadataKeySyncIdentifier: workout.id.uuidString, HKMetadataKeySyncVersion: 1])
        try await builder.endCollection(at: end)
        guard let saved = try await builder.finishWorkout() else { throw Problem.unavailable }
        return saved
    }
    struct WorkoutDetails {
        var calories: Double?
        var averageHeartRate: Double?
    }
    func details(id: UUID) async throws -> WorkoutDetails? {
        try await requestReadAccess()
        let match = HKQuery.predicateForObject(with: id)
        guard let workout = try await HKSampleQueryDescriptor(predicates:[.workout(match)], sortDescriptors: [], limit:1)
            .result(for:store).first else { return nil }
        let bpm = HKUnit.count().unitDivided(by:.minute())
        return WorkoutDetails(calories:workout.statistics(for:energy)?.sumQuantity()?.doubleValue(for:.kilocalorie()),
                              averageHeartRate:workout.statistics(for:heart)?.averageQuantity()?.doubleValue(for:bpm))
    }
    func requestReadAccess() async throws {
        try requireHealth()
        try await store.requestAuthorization(toShare: [], read: [sleep, workoutType, energy, heart])
    }

    func dailyEnergy(on date: Date) async throws -> Double? {
        try await requestReadAccess()
        guard let day = Calendar.current.dateInterval(of: .day, for: date) else { return nil }
        let bounds = HKQuery.predicateForSamples(withStart: day.start, end: day.end, options: .strictEndDate)
        let workouts = try await HKSampleQueryDescriptor(predicates: [.workout(bounds)], sortDescriptors: []).result(for: store)
        return WorkoutEnergy.total(workouts.compactMap { workout in
            guard workout.endDate >= day.start && workout.endDate < day.end else { return nil }
            let source = workout.sourceRevision.source
            return WorkoutEnergy(interval: DateInterval(start: workout.startDate, end: workout.endDate),
                                 kcal: workout.statistics(for: energy)?.sumQuantity()?.doubleValue(for: .kilocalorie()),
                                 strava: source.bundleIdentifier.localizedCaseInsensitiveContains("strava") ||
                                    source.name.localizedCaseInsensitiveContains("strava"))
        })
    }
    func recentSleep() async throws -> [SleepNight] {
        try await requestReadAccess()
        let end = Date.now
        let start = Calendar.current.date(byAdding: .day, value: -8, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart:start, end:end)
        let samples = try await HKSampleQueryDescriptor(predicates: [.categorySample(type:sleep, predicate:predicate)],
                                                         sortDescriptors: []).result(for:store)
        let asleep = HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue)
        let groups = Dictionary(grouping: samples.filter { asleep.contains($0.value) }) { sample in
            // Assign evening segments to the night that ends the following morning.
            Calendar.current.startOfDay(for: Calendar.current.date(byAdding:.hour,value:6,to:sample.endDate) ?? sample.endDate)
        }
        return groups.map { day, group in
            var merged: [DateInterval] = []
            for interval in group.map({ DateInterval(start:$0.startDate,end:$0.endDate) }).sorted(by:{ $0.start < $1.start }) {
                if let last = merged.last, last.end >= interval.start {
                    merged[merged.count - 1] = DateInterval(start:last.start,end:max(last.end,interval.end))
                } else { merged.append(interval) }
            }
            return SleepNight(date: day, time: merged.reduce(0) { $0 + $1.duration })
        }.sorted { $0.date > $1.date }
    }
}
struct SleepNight: Identifiable {
    var date: Date
    var time: TimeInterval
    var id: Date { date }
}

struct SleepView: View {
    @Environment(GymStore.self) private var store
    @State private var nights: [SleepNight] = []
    @State private var loaded = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        List {
            Section {
                if !loaded { ProgressView() }
                else if nights.isEmpty { Text("No data. Check Health permissions.") }
                ForEach(nights) { night in
                    let minutes = Int(night.time / 60)
                    LabeledContent(night.date.formatted(date:.abbreviated,time:.omitted), value: "\(minutes / 60) h \(minutes % 60) m")
                }
            } header: { Text("Recent nights") } footer: { Text("Sleep stays on this device.") }
        }
        .navigationTitle("Sleep")
        .task(id: phase) { if phase == .active { await refresh() } }
        .refreshable { await refresh() }
    }

    private func refresh() async {
        do {
            let result = try await HealthBridge().recentSleep()
            guard !Task.isCancelled else { return }
            nights = result
        } catch {
            guard !Task.isCancelled else { return }
            nights = []
            store.error = error.localizedDescription
        }
        loaded = true
    }
}

struct WorkoutSummary: View {
    @Environment(GymStore.self) private var store
    let id: UUID
    @State private var healthBusy = false
    @State private var askWrite = false
    @State private var details: HealthBridge.WorkoutDetails?
    var body: some View {
        if let workout = store.workout(id) {
            List {
                Section {
                    LabeledContent("Duration", value: Duration.seconds(workout.duration).formatted(.time(pattern:.minuteSecond)))
                    LabeledContent("Sets recorded", value: String(workout.logged))
                }
                ForEach(workout.slots.filter { !$0.sets.isEmpty }) { slot in
                    Section(slot.exercise.name) {
                        ForEach(Array(slot.sets.enumerated()), id: \.element.id) { index, set in
                            LabeledContent("Set \(index + 1)", value: "\(set.pounds.formatted()) lb × \(set.reps)")
                        }
                    }
                }
                if workout.lifter == store.data.owner {
                    WorkoutShare(workout: workout)
                    Section("Apple Health") {
                        if workout.healthID != nil {
                            Label("Health workout linked", systemImage:"checkmark.circle")
                            if let details, details.calories != nil || details.averageHeartRate != nil {
                                LabeledContent("Active energy", value: details.calories.map { "\($0.formatted(.number.precision(.fractionLength(0)))) kcal" } ?? "Unavailable")
                                LabeledContent("Average heart rate", value: details.averageHeartRate.map { "\($0.formatted(.number.precision(.fractionLength(0)))) bpm" } ?? "Unavailable")
                            } else {
                                Text("No data. Check Health permissions.")
                            }
                        }
                        else {
                            Button("Link an existing Watch workout") { health(for: workout, link: true) }.disabled(healthBusy)
                            Button("Save duration to Apple Health") { askWrite = true }.disabled(healthBusy)
                        }
                    }
                } else {
                    Section("Apple Health") { Text("Available only for the owner of this phone.") }
                }
            }
            .navigationTitle("Workout saved")
            .task(id: workout.healthID) {
                details = nil
                guard workout.lifter == store.data.owner, let id = workout.healthID else { return }
                do { details = try await HealthBridge().details(id: id) }
                catch { if !Task.isCancelled { store.error = error.localizedDescription } }
            }
            .confirmationDialog("Save a workout to Apple Health?", isPresented: $askWrite, titleVisibility: .visible) {
                Button("Save duration") { health(for:workout, link:false) }
                Button("Cancel", role:.cancel) {}
            } message: {
                Text("If you recorded it on Apple Watch, link that workout instead.")
            }
        }
    }
    private func health(for workout: Workout, link: Bool) {
        guard workout.lifter == store.data.owner && !healthBusy else { return }
        healthBusy = true
        Task {
            defer { healthBusy = false }
            do {
                let api = HealthBridge()
                let record = try await (link ? api.link(workout) : api.write(workout))
                store.updateWorkout(workout.id) { $0.healthID = record.uuid }
            } catch {
                store.error = error.localizedDescription
            }
        }
    }
}

private struct WorkoutShare: View {
    let workout: Workout
    @State private var url: URL?
    @State private var failed = false

    var body: some View {
        Section("Strava") {
            if let url {
                ShareLink(item: url) { Label("Save or share FIT file", systemImage: "square.and.arrow.up") }
                Text("Choose Save to Files, then select that file on Strava. Check the signed-in account and existing activities first.")
                Link("Open Strava upload", destination: URL(string: "https://www.strava.com/upload/select")!)
            } else if failed {
                Text("Couldn’t prepare this workout file.")
            }
            if workout.healthID != nil {
                Label("Skip this upload if Strava already imported your Apple Watch workout.", systemImage: "exclamationmark.triangle")
            }
        }
        .task(id: workout.id) {
            guard let file = WorkoutFile(workout) else { failed = true; return }
            do {
                let folder = FileManager.default.temporaryDirectory.appending(path: workout.id.uuidString)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let path = folder.appending(path: file.name)
                try file.bytes.write(to: path, options: [.atomic, .completeFileProtection])
                url = path
            } catch { failed = true }
        }
    }
}
