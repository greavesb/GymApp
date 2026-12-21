import Foundation

enum TrainingDay: String, Codable, CaseIterable, Identifiable {
    case upper = "Upper body", lower = "Lower body", full = "Full body"
    var id: Self { self }
}
enum LoadBasis: String, Codable {
    case total = "Total load", dumbbell = "Per dumbbell", bodyweight = "Bodyweight / added load", stack = "Stack load"
}
enum Movement: String, Codable {
    case press, pull, row, triceps, squat, bridge, curl, singleLeg, hinge, overhead, core
}
struct Exercise: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var movement: Movement
    var load: LoadBasis = .total
    var sets = 2
    var lowReps = 8
    var highReps = 12
    var benchmark: String? = nil
}
enum Effort: String, Codable, CaseIterable {
    case easy = "Easy", appropriate = "About right", hard = "Hard"
}
struct SetRecord: Codable, Identifiable {
    var id = UUID()
    var pounds: Double
    var reps: Int
    var effort: Effort
}
struct TrainingSlot: Codable, Identifiable {
    var id = UUID()
    var exercise: Exercise
    var sets: [SetRecord] = []
    var skipped = false
}
struct Workout: Codable, Identifiable {
    var id = UUID()
    var lifter: UUID
    var day: TrainingDay
    var started: Date
    var finished: Date? = nil
    var slots: [TrainingSlot]
    var healthID: UUID? = nil
    var holdIncrease = false
    var timeZoneID: String? = TimeZone.current.identifier
    var duration: TimeInterval { max(0, (finished ?? .now).timeIntervalSince(started)) }
    var logged: Int { slots.reduce(0) { $0 + $1.sets.count } }
}
struct Lifter: Codable, Identifiable {
    var id = UUID()
    var name: String
    var theme: String? = nil
    var bodyweight: Double? = nil
    var comparison: Comparison? = nil
    enum Comparison: String, Codable, CaseIterable { case female, male }
}
struct SetTarget {
    var pounds: Double?
    var reps: Int
    var reason: String
}
enum Programming {
    static let exercises: [Exercise] = [
        .init(id:"db-bench", name:"Dumbbell bench press", movement:.press, load:.dumbbell, sets:3),
        .init(id:"pull-up", name:"Pull-ups", movement:.pull, load:.bodyweight, lowReps:5, highReps:8, benchmark:"pull-up"),
        .init(id:"low-row", name:"Low row", movement:.row, load:.stack),
        .init(id:"db-row", name:"Chest-supported dumbbell row", movement:.row, load:.dumbbell),
        .init(id:"dip", name:"Triceps dips", movement:.triceps, load:.bodyweight, lowReps:5, highReps:10, benchmark:"dip"),
        .init(id:"squat", name:"Barbell squat", movement:.squat, sets:3, lowReps:6, highReps:10, benchmark:"squat"),
        .init(id:"bridge", name:"Glute bridge", movement:.bridge, sets:3),
        .init(id:"seated-curl", name:"Seated leg curl", movement:.curl, load:.stack),
        .init(id:"lying-curl", name:"Lying leg curl", movement:.curl, load:.stack),
        .init(id:"lunge", name:"Reverse lunge", movement:.singleLeg, load:.dumbbell),
        .init(id:"split-squat", name:"Split squat", movement:.singleLeg, load:.dumbbell),
        .init(id:"rdl", name:"Romanian deadlift", movement:.hinge, sets:3),
        .init(id:"kb-deadlift", name:"Kettlebell deadlift", movement:.hinge, sets:3),
        .init(id:"db-overhead", name:"Dumbbell overhead press", movement:.overhead, load:.dumbbell),
        .init(id:"machine-overhead", name:"Machine shoulder press", movement:.overhead, load:.stack),
        .init(id:"pulldown", name:"Lat pulldown", movement:.pull, load:.stack),
        .init(id:"step-up", name:"Step-up", movement:.singleLeg, load:.dumbbell),
        .init(id:"dead-bug", name:"Dead bug", movement:.core, load:.bodyweight),
        .init(id:"floor-press", name:"Dumbbell floor press", movement:.press, load:.dumbbell),
        .init(id:"bench", name:"Barbell bench press", movement:.press, sets:3, benchmark:"bench-press"),
        .init(id:"pushdown", name:"Cable triceps pushdown", movement:.triceps, load:.stack),
        .init(id:"goblet", name:"Goblet squat", movement:.squat),
        .init(id:"hip-thrust", name:"Hip thrust", movement:.bridge),
        .init(id:"barbell-overhead", name:"Barbell overhead press", movement:.overhead, benchmark:"overhead-press")
    ]

    static func plan(_ day: TrainingDay, on date: Date = .now, calendar: Calendar = .current) -> [Exercise] {
        let alternate = calendar.component(.weekOfYear, from: date).isMultiple(of: 2)
        let ids: [String]
        switch day {
        case .upper: ids = ["db-bench", "pull-up", alternate ? "db-row" : "low-row", "dip"]
        case .lower: ids = ["squat", "bridge", alternate ? "lying-curl" : "seated-curl", alternate ? "split-squat" : "lunge"]
        case .full: ids = [
            alternate ? "kb-deadlift" : "rdl", alternate ? "machine-overhead" : "db-overhead",
            alternate ? "low-row" : "pulldown", "step-up", "dead-bug"
        ]
        }
        return ids.compactMap { id in exercises.first { $0.id == id } }
    }
    static func target(for exercise: Exercise, history: [Workout], lifter: UUID, holdIncrease: Bool = false) -> SetTarget {
        let previous = history.filter { $0.lifter == lifter && $0.finished != nil }
            .sorted { ($0.finished ?? .distantPast) > ($1.finished ?? .distantPast) }
            .lazy.compactMap { workout in
                workout.slots.first { $0.exercise.id == exercise.id && !$0.sets.isEmpty }
            }.first
        let planned = exercises.first { $0.id == exercise.id }?.sets ?? exercise.sets
        let workSets = (previous?.sets ?? []).prefix(planned)
        guard let last = workSets.last else {
            return .init(pounds: exercise.load == .bodyweight ? 0 : nil, reps: exercise.lowReps,
                         reason: "Choose a comfortable starting load.")
        }
        let comparable = workSets.count == planned &&
            workSets.allSatisfy { $0.pounds == last.pounds && $0.effort != .hard }
        let minimumReps = workSets.map(\.reps).min() ?? exercise.lowReps
        if comparable, minimumReps >= exercise.highReps, !holdIncrease {
            let increment: Double = exercise.load == .dumbbell ? 2.5 : 5
            return .init(pounds: last.pounds + increment, reps: exercise.lowReps,
                         reason: "You hit the top of the range on each set. Try the next available load.")
        }
        let reps = comparable && !holdIncrease ? minimumReps + 1 : minimumReps
        return .init(pounds: last.pounds, reps: min(exercise.highReps, max(exercise.lowReps, reps)),
                     reason: holdIncrease ? "Keep your previous load while you review recovery." : "Build reps at your previous load.")
    }
    struct DayTotal: Identifiable {
        let id: Date
        let value: Double
    }

    static func dailyTotals(_ exercise: Exercise, history: [Workout], lifter: UUID,
                            calendar: Calendar = .current) -> [DayTotal] {
        var totals: [Date: Double] = [:]
        for workout in history where workout.lifter == lifter {
            guard let finish = workout.finished else { continue }
            let day = calendar.startOfDay(for: finish)
            for slot in workout.slots where slot.exercise.id == exercise.id {
                for set in slot.sets {
                    totals[day, default: 0] += Double(set.reps) * (exercise.load == .bodyweight ? 1 : set.pounds)
                }
            }
        }
        return totals.map { DayTotal(id: $0.key, value: $0.value) }.sorted { $0.id < $1.id }
    }

    static func weeklyVisits(_ history: [Workout], lifter: UUID, now: Date = .now, calendar: Calendar = .current) -> Int {
        var week = calendar
        week.firstWeekday = 2
        guard let interval = week.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return Set(history.compactMap { workout -> Date? in
            guard workout.lifter == lifter, workout.logged > 0, let end = workout.finished,
                  end >= interval.start, end < interval.end else { return nil }
            return week.startOfDay(for: end)
        }).count
    }
}

struct ExerciseBanner: Codable, Identifiable {
    var id: String
    var exercise: String
    var lifter: String
    var tier: String
}
