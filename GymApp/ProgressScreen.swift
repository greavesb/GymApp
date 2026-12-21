import SwiftUI
import Charts

struct ProgressViewScreen: View {
    @Environment(GymStore.self) private var store
    let owner: Lifter
    var body: some View {
        let lifter = store.data.lifters.first { $0.id == store.activeLifter } ?? owner
        let history = store.completed.filter { $0.lifter == lifter.id }.sorted { $0.started > $1.started }
        let exercises = Dictionary(grouping: history.flatMap(\.slots).filter { !$0.sets.isEmpty }, by: { $0.exercise.id })
        List {
            Section {
                Picker("Lifter", selection: Binding(get:{lifter.id},set:{store.activeLifter = $0})) {
                    ForEach(store.data.lifters) { Text($0.name).tag($0.id) }
                }
            }
            Section("Exercise progress") {
                if exercises.isEmpty { Text("Complete a workout to see exercise progress.").foregroundStyle(.secondary) }
                ForEach(exercises.keys.sorted(), id:\.self) { key in
                    if let slots = exercises[key], let exercise = slots.first?.exercise {
                        let sets = slots.flatMap(\.sets)
                        let best = sets.max { lhs, rhs in lhs.pounds == rhs.pounds ? lhs.reps < rhs.reps : lhs.pounds < rhs.pounds }
                        NavigationLink {
                            List {
                                VolumeChart(exercise: exercise, history: history, lifter: lifter.id)
                                if let grade = StrengthBenchmarks.rate(exercise, for:lifter, sets:sets) {
                                    Section("GymApp tier") {
                                        Text(grade.tier).font(.app(.headline))
                                        if let next = grade.next, let gap = grade.gap {
                                            Text("Next: \(next) · \(gap.formatted(.number.precision(.fractionLength(0...1)))) lb estimated maximum")
                                        }
                                        LabeledContent("Estimated maximum", value:"\(grade.estimate.formatted(.number.precision(.fractionLength(0)))) lb")
                                        Text("Compared with \(grade.count.formatted()) self-reported gym records in the reference group.")
                                            .font(.app(.caption))
                                        Link("Powered by FitnessVolt · CC BY 4.0", destination:URL(string:"https://fitnessvolt.com/strength-standards/strength-data/")!)
                                    }
                                } else { Text("A rating requires a supported exercise, profile and comparable set.").foregroundStyle(.secondary) }
                                Section("Recent sets") {
                                    ForEach(sets.prefix(25)) { set in Text("\(set.pounds.formatted()) lb × \(set.reps)") }
                                }
                            }.navigationTitle(exercise.name)
                        } label: {
                            VStack(alignment:.leading) {
                                Text(exercise.name)
                                if let best { Text("Best: \(best.pounds.formatted()) lb × \(best.reps)").font(.app(.caption)).foregroundStyle(.secondary) }
                            }
                        }
                    }
                }
            }
            Section("Workout history") {
                ForEach(history) { workout in
                    NavigationLink {
                        WorkoutSummary(id: workout.id)
                    } label: {
                        LabeledContent(workout.day.rawValue, value: workout.started.formatted(date:.abbreviated,time:.omitted))
                    }
                }
            }
        }.navigationTitle("Progress")
    }
}

private struct VolumeChart: View {
    let exercise: Exercise
    let history: [Workout]
    let lifter: UUID

    var body: some View {
        let days = Programming.dailyTotals(exercise, history: history, lifter: lifter)
        let metric = exercise.load == .bodyweight ? "Reps" : "Volume (lb × reps)"
        let suffix = exercise.load == .dumbbell ? " · per dumbbell" : ""
        Section("Daily \(metric.lowercased())\(suffix)") {
            Chart(days) { day in
                LineMark(x: .value("Date", day.id, unit: .day), y: .value(metric, day.value))
                PointMark(x: .value("Date", day.id, unit: .day), y: .value(metric, day.value))
            }
            .frame(height: 185)
            .accessibilityLabel("Daily \(metric)\(suffix)")
            if let latest = days.last {
                LabeledContent(latest.id.formatted(date: .abbreviated, time: .omitted), value: latest.value.formatted())
            }
        }
    }
}
