import SwiftUI

@main
struct GymApp: App {
    @State private var store = GymStore()
    init() { Theme.configureBars() }
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .font(.app())
        }
    }
}

struct RootView: View {
    @State private var tab = 0
    @Environment(GymStore.self) private var store
    var body: some View {
        @Bindable var store = store
        Group {
            if let owner = store.owner {
                let active = store.data.lifters.first { $0.id == store.activeLifter } ?? owner
                TabView(selection: $tab) {
                    NavigationStack { TodayView(owner: owner) }
                        .tabItem { Label("Today", systemImage: "calendar") }.tag(0)
                    NavigationStack { ProgressViewScreen(owner: owner) }
                        .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }.tag(1)
                    NavigationStack { CastleView() }
                        .tabItem { Label("Castle", systemImage: "shield.lefthalf.filled") }.tag(2)
                    NavigationStack { NutritionView() }
                        .tabItem { Label("Food", systemImage: "fork.knife") }.tag(3)
                    NavigationStack { SleepView() }
                        .tabItem { Label("Sleep", systemImage: "moon.stars") }.tag(4)
                }.tint(tab == 2 ? Theme.brass.color : tab >= 3 ? owner.accent : active.accent)
            } else {
                NavigationStack { SetupView() }
            }
        }
        .alert("GymApp", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK") { store.error = nil }
        } message: { Text(store.error ?? "") }
    }
}

struct SetupView: View {
    @Environment(GymStore.self) private var store
    @State private var owner = ""
    @State private var partner = ""
    var body: some View {
        Form {
            Section {
                TextField("Your name", text: $owner).textContentType(.givenName)
                TextField("Partner’s name", text: $partner).textContentType(.givenName)
                Button("Set up GymApp") {
                    store.setup(owner: owner.trimmingCharacters(in: .whitespacesAndNewlines),
                                partner: partner.trimmingCharacters(in: .whitespacesAndNewlines))
                }.disabled(owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                           partner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } header: {
                Text("Profiles on this phone")
            } footer: {
                Text("This build stores your records on this phone. Partner logging is available on this device.")
            }
        }.navigationTitle("GymApp")
    }
}

struct TodayView: View {
    @Environment(GymStore.self) private var store
    let owner: Lifter
    @State private var route: UUID? = nil
    private var selected: UUID { store.activeLifter ?? owner.id }
    var body: some View {
        List {
            Section("This week") {
                ForEach(store.data.lifters) { person in
                    LabeledContent(person.name, value: "\(Programming.weeklyVisits(store.completed, lifter: person.id)) / 3 visits")
                }
            }
            if let active = store.active(selected) {
                Section { Button("Resume \(active.day.rawValue.lowercased())") { route = active.id } }
            }
            Section("Workout plan · \(store.data.lifters.first { $0.id == selected }?.name ?? owner.name)") {
                ForEach(TrainingDay.allCases) { day in
                    NavigationLink {
                        PlanView(day: day, lifter: selected)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(day.rawValue).font(.app(.headline))
                            Text("\(Programming.plan(day).count) exercises · About 40 min")
                                .font(.app(.subheadline)).foregroundStyle(.secondary)
                        }.padding(.vertical, 4)
                    }
                }
            }
            Section {
                Button {
                    store.activeLifter = selected == owner.id ? store.data.lifters.first { $0.id != owner.id }?.id : owner.id
                } label: {
                    Label(selected == owner.id ? "Log for partner" : "Return to my workouts", systemImage: "person.2")
                }
            } footer: {
                if let person = store.data.lifters.first(where: { $0.id == selected }) {
                    Text("Logging for \(person.name)")
                }
            }
        }
        .navigationTitle("Today")
        .toolbar { NavigationLink { SettingsView(owner: owner) } label: { Label("Settings", systemImage: "gearshape") } }
        .navigationDestination(item: $route) { id in WorkoutView(id: id) }
    }
}

struct PlanView: View {
    @Environment(GymStore.self) private var store
    let day: TrainingDay
    let lifter: UUID
    @State private var hold = false
    @State private var workoutID: UUID?
    @State private var recoveryNotes: [String] = []
    @State private var checkingRecovery = false
    var body: some View {
        List {
            Section("About 40 min") {
                ForEach(Programming.plan(day)) { exercise in
                    let target = Programming.target(for:exercise, history:store.completed, lifter:lifter, holdIncrease: hold)
                    VStack(alignment:.leading, spacing: 4) {
                        Text(exercise.name).font(.app(.headline))
                        Text("\(exercise.sets) sets · \(target.reps) reps" + (target.pounds.map { " · \($0.formatted()) lb" } ?? ""))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if store.data.recoverySuggestions && lifter == store.data.owner {
                Section {
                    Button("Review sleep and nutrition") { reviewRecovery() }.disabled(checkingRecovery)
                    ForEach(recoveryNotes, id: \.self) { Text($0).font(.app(.footnote)).foregroundStyle(.secondary) }
                    Toggle("Hold load increases this session", isOn: $hold)
                }
            }
            Section {
                Button(store.active(lifter) == nil ? "Start workout" : "Resume active workout") {
                    workoutID = store.start(day, lifter:lifter, holdIncrease: hold)
                }.fontWeight(.semibold)
            }
        }.navigationTitle(day.rawValue).navigationDestination(item: $workoutID) { WorkoutView(id: $0) }
    }
    private func reviewRecovery() {
        checkingRecovery = true
        Task {
            defer { checkingRecovery = false }
            var notes: [String] = []
            if let nights = try? await HealthBridge().recentSleep(), let latest = nights.first,
               Calendar.current.isDateInToday(latest.date), nights.count >= 4 {
                let previous = nights.dropFirst().map(\.time).sorted()
                if previous[previous.count / 2] - latest.time >= 3_600 {
                    notes.append("Last night’s recorded sleep was at least an hour below your recent median.")
                }
            }
            if let yesterday = Calendar.current.date(byAdding:.day,value:-1,to:.now),
               (store.data.completedFoodDays ?? []).contains(where:{ Calendar.current.isDate($0, inSameDayAs:yesterday) }) {
                let logged = NutritionMath.totals(store.diary(on:yesterday).flatMap(\.ingredients))
                if !logged.incomplete.contains("Calories"), let energy = logged.values.energy,
                   let goal = store.data.goals.energy(activeEnergy:nil), energy > 0, energy < goal * 0.8 {
                    notes.append("Yesterday’s confirmed food log was below your selected base energy target.")
                }
            }
            recoveryNotes = notes.isEmpty ? ["No adjustment suggested from the available records."] :
                notes + ["If you feel under-recovered, consider holding your planned load increase."]
        }
    }
}

struct WorkoutView: View {
    @Environment(GymStore.self) private var store
    let id: UUID
    @State private var slotID: UUID?
    @State private var pounds = ""
    @State private var reps = ""
    @State private var effort: Effort = .appropriate
    @State private var swap = false
    @State private var confirmFinish = false
    @State private var showOverview = false

    private var current: Workout? { store.workout(id) }
    private func slot(in workout: Workout) -> TrainingSlot? {
        if let slotID, let slot = workout.slots.first(where: { $0.id == slotID }) { return slot }
        return workout.slots.first { !$0.skipped && $0.sets.count < $0.exercise.sets } ?? workout.slots.last
    }
    var body: some View {
        Group {
            if let workout = current {
                if workout.finished != nil { WorkoutSummary(id: id) }
                else if let slot = slot(in: workout) { logger(workout, slot) }
            } else {
                ContentUnavailableView("Workout unavailable", systemImage: "dumbbell")
            }
        }
    }
    private func reload(_ workout: Workout, _ slot: TrainingSlot) {
        let target = Programming.target(for: slot.exercise, history: store.completed, lifter: workout.lifter,
                                        holdIncrease: workout.holdIncrease)
        pounds = (slot.sets.last?.pounds ?? target.pounds).map { $0.formatted(.number.grouping(.never)) } ?? ""
        reps = String(slot.sets.last?.reps ?? target.reps)
        effort = .appropriate
    }
    private func logger(_ workout: Workout, _ slot: TrainingSlot) -> some View {
        let complete = slot.sets.count >= slot.exercise.sets
        let target = Programming.target(for:slot.exercise, history:store.completed, lifter:workout.lifter,
                                        holdIncrease: workout.holdIncrease)
        let person = store.data.lifters.first { $0.id == workout.lifter }?.name ?? "Lifter"
        return List {
            Section {
                VStack(alignment:.leading, spacing:8) {
                    Text(slot.exercise.name).font(.app(.title2))
                    Text("Logging for \(person) · \(slot.exercise.load.rawValue)").foregroundStyle(.secondary)
                    Text(workout.started, style: .timer).monospacedDigit().font(.app(.caption))
                }
                if slot.sets.isEmpty { Button("Swap exercise") { swap = true } }
            }
            Section(complete ? "Exercise complete" : "Set \(slot.sets.count + 1) of \(slot.exercise.sets)") {
                ForEach(Array(slot.sets.enumerated()), id: \.element.id) { index, record in
                    LabeledContent("Set \(index + 1)", value: "\(record.pounds.formatted()) lb × \(record.reps)")
                }
                if !complete {
                    Text(target.reason).foregroundStyle(.secondary).font(.app(.footnote))
                    TextField("Weight in pounds", text: $pounds).keyboardType(.decimalPad)
                    TextField("Reps", text: $reps).keyboardType(.numberPad)
                    Picker("Effort", selection: $effort) {
                        ForEach(Effort.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Button("Save set") { save(workout, slot) }.fontWeight(.semibold)
                }
                Button("Add set", systemImage: "plus.circle") {
                    editSlot(workout.id, slot.id) {
                        $0.exercise.sets += 1
                        $0.skipped = false
                    }
                }
                if !slot.sets.isEmpty {
                    Button("Undo last set") {
                        editSlot(workout.id, slot.id) { _ = $0.sets.popLast() }
                    }
                }
            }
            Section {
                Button(complete ? "Next exercise" : "Skip remaining sets") {
                    if !complete { editSlot(workout.id, slot.id) { $0.skipped = true } }
                    if let refreshed = current,
                       let next = refreshed.slots.first(where: { !$0.skipped && $0.sets.count < $0.exercise.sets }) {
                        slotID = next.id
                        reload(refreshed, next)
                    } else { confirmFinish = true }
                }
                Button("Finish workout") { confirmFinish = true }.disabled(workout.logged == 0)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(workout.day.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("Exercises") { showOverview = true } }
        .onAppear { slotID = slot.id; reload(workout, slot) }
        .onChange(of: slot.id) { reload(workout, slot) }
        .confirmationDialog("Save this workout?", isPresented: $confirmFinish, titleVisibility: .visible) {
            Button("Finish and save") {
                guard workout.logged > 0 else { store.error = "Log at least one set before finishing."; return }
                store.updateWorkout(workout.id) { $0.finished = .now }
            }
            Button("Keep logging", role: .cancel) {}
        }
        .sheet(isPresented: $swap) {
            NavigationStack {
                List(available(in: workout).filter { $0.movement == slot.exercise.movement }) { replacement in
                    Button(replacement.name) {
                        editSlot(workout.id, slot.id) { $0.exercise = replacement }
                        if let current, let updated = self.slot(in: current) { reload(current, updated) }
                        swap = false
                    }
                }.navigationTitle("Swap exercise")
                    .toolbar { Button("Done") { swap = false } }
            }
        }
        .sheet(isPresented: $showOverview) {
            NavigationStack {
                List {
                    Section("This workout") {
                        ForEach(workout.slots) { entry in
                            Button {
                                slotID = entry.id
                                reload(workout, entry)
                                showOverview = false
                            } label: {
                                LabeledContent(entry.exercise.name, value: "\(entry.sets.count)/\(entry.exercise.sets)")
                            }
                        }
                    }
                    Section("Add exercise") {
                        ForEach(available(in: workout)) { exercise in
                            Button(exercise.name, systemImage: "plus") {
                                if let added = store.addExercise(exercise, to: workout.id) {
                                    slotID = added
                                    showOverview = false
                                }
                            }
                        }
                    }
                }.navigationTitle("Exercises")
                    .toolbar { Button("Done") { showOverview = false } }
            }
        }
    }
    private func available(in workout: Workout) -> [Exercise] {
        Programming.exercises.filter { exercise in
            !workout.slots.contains { $0.exercise.id == exercise.id }
        }
    }
    private func editSlot(_ workout: UUID, _ slot: UUID, _ update: (inout TrainingSlot) -> Void) {
        store.updateWorkout(workout) { session in
            guard session.finished == nil, let index = session.slots.firstIndex(where: { $0.id == slot }) else { return }
            update(&session.slots[index])
        }
    }
    private func save(_ workout: Workout, _ slot: TrainingSlot) {
        guard let weight = Double(pounds.replacingOccurrences(of:",", with: ".")), weight.isFinite, weight >= 0,
              let repetitions = Int(reps), (1...999).contains(repetitions) else {
            store.error = "Enter a valid nonnegative weight and a whole number of reps."
            return
        }
        editSlot(workout.id, slot.id) { entry in
            guard entry.sets.count < entry.exercise.sets else { return }
            entry.skipped = false
            entry.sets.append(.init(pounds: weight, reps: repetitions, effort: effort))
        }
    }
}
