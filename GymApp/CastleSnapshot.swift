import Foundation

enum Structure: String, CaseIterable, Identifiable {
    case gate, tower
    var id: String { rawValue }
    var title: String { self == .gate ? "Gatehouse" : "East tower" }
    var cost: Int { self == .gate ? 3 : 6 }
}

struct CastleSnapshot {
    struct Trophy: Identifiable {
        let id: String
        let title: String
        let earned: Bool
        let detail: String
    }
    struct Zone: Identifiable {
        let id: String
        let title: String
        let trophies: [Trophy]
        var count: Int { trophies.filter(\.earned).count }
    }
    struct Resident: Identifiable {
        var id: UUID
        let name: String
        let workouts: Int
        let banners: [ExerciseBanner]
        let next: [String]
        var flagCount: Int { banners.count + (workouts >= 3 ? 1 : 0) }
    }

    let visits: Int
    let built: Set<String>
    let people: [Resident]
    let zones: [Zone]
    let discoveries: [ExerciseBanner]
    var bannerCount: Int { people.reduce(0) { $0 + $1.flagCount } }
    var defended: Bool { visits >= 6 }
    func canBuild(_ structure: Structure) -> Bool {
        !built.contains(structure.id) && visits >= structure.cost && (structure == .gate || built.contains("gate"))
    }
    func requirement(_ structure: Structure) -> String {
        if built.contains(structure.id) { return "Built permanently with \(structure.cost) weekly visits." }
        if structure == .tower && !built.contains("gate") {
            return "Build the gatehouse first and reach 6 visits this week."
        }
        let remaining = max(0, structure.cost - visits)
        return remaining == 0 ? "Ready to build." : "\(visits) of \(structure.cost) visits this week · \(remaining) to go."
    }

    init(data: GymData, now: Date = .now) {
        let history = data.workouts.filter { $0.finished != nil && $0.logged > 0 }
        let weekly = data.lifters.reduce(0) {
            $0 + min(3, Programming.weeklyVisits(history, lifter: $1.id, now: now))
        }
        visits = weekly
        built = data.upgrades
        var found: [ExerciseBanner] = []
        var residents: [Resident] = []
        var rooms: [Zone] = []
        for lifter in data.lifters {
            let sessions = history.filter { $0.lifter == lifter.id }
            let slots = sessions.flatMap(\.slots)
            let prefix = lifter.id.uuidString + ":"
            var seen = Set<[String]>()
            var banners = (data.earnedExerciseBanners ?? []).filter { banner in
                let matches = banner.id.hasPrefix(prefix) || banner.lifter == lifter.name
                return matches && seen.insert([banner.exercise, banner.tier]).inserted
            }
            var upcoming: [String] = []
            var trophies: [Trophy] = []
            for exercise in Programming.exercises where exercise.load == .total && exercise.benchmark != nil {
                let sets = slots.filter { $0.exercise.id == exercise.id }.flatMap(\.sets)
                let result = StrengthBenchmarks.rate(exercise, for: lifter, sets: sets)
                if let result, StrengthBenchmarks.tiers.contains(where: { $0.1 == result.tier }),
                   seen.insert([exercise.name, result.tier]).inserted {
                    let banner = ExerciseBanner(id: prefix + exercise.id + ":" + result.tier,
                                                exercise: exercise.name, lifter: lifter.name, tier: result.tier)
                    banners.append(banner)
                    found.append(banner)
                }
                let tier = StrengthBenchmarks.tiers.last { seen.contains([exercise.name, $0.1]) }?.1
                let detail: String
                if let next = result?.next, let gap = result?.gap {
                    let pounds = gap.formatted(.number.precision(.fractionLength(0...1)).rounded(rule: .up))
                    detail = "\(pounds) lb to \(next) on estimated maximum."
                    upcoming.append(exercise.name + " · " + detail)
                } else if (lifter.bodyweight ?? 0) <= 0 || lifter.comparison == nil {
                    detail = "Set bodyweight and comparison in Profile."
                } else if result == nil {
                    detail = "Log a weighted set of 1–10 reps. A supported comparison group is required."
                } else { detail = "Highest tier reached." }
                if exercise.id == "squat" || exercise.id == "bench" {
                    trophies.append(Trophy(id: exercise.id, title: exercise.name, earned: tier != nil,
                                           detail: (tier.map { $0 + " · " } ?? "") + detail))
                }
            }
            trophies.append(Trophy(id: "first", title: "First 3 workouts", earned: sessions.count >= 3,
                                   detail: "\(min(3, sessions.count)) of 3 finished workouts."))
            residents.append(Resident(id: lifter.id, name: lifter.name, workouts: sessions.count,
                                      banners: banners, next: upcoming))
            rooms.append(Zone(id: lifter.id.uuidString, title: lifter.name, trophies: trophies))
        }
        var shared = Structure.allCases.map { item in
            let done = data.upgrades.contains(item.id)
            let condition = item == .gate ? "Reach 3 weekly visits." : "Build the gatehouse and reach 6 weekly visits."
            return Trophy(id: item.id, title: item.title, earned: done,
                          detail: done ? "Built together." : condition + " Select Build in Castle.")
        }
        shared.append(Trophy(id: "defense", title: "Weekly defense", earned: weekly >= 6,
                             detail: "\(weekly) of 6 visits this week. Each lifter contributes up to 3."))
        rooms.append(Zone(id: "together", title: "Together", trophies: shared))
        people = residents
        zones = rooms
        discoveries = found
    }
}
