import Foundation

struct StrengthBenchmarks {
    struct Source: Decodable {
        struct Row: Decodable { var lift: String; var sex: String; var gym: Population? }
        struct Population: Decodable { var weight_classes: [Cohort] }
        struct Cohort: Decodable { var weight_class: String; var sample_size: Int; var percentiles: [String: Double] }
        var responses: [Row]
    }
    struct Result {
        var tier: String
        var next: String?
        var gap: Double?
        var estimate: Double
        var count: Int
    }
    private static let source: Source? = {
        guard let url = Bundle.main.url(forResource:"fitnessvolt-percentiles", withExtension:"json"),
              let data = try? Data(contentsOf:url) else { return nil }
        return try? JSONDecoder().decode(Source.self, from:data)
    }()
    static let tiers = [("p10","Beginner"),("p25","Novice"),("p50","Intermediate"),("p75","Advanced"),("p95","Elite")]
    static func rate(_ exercise: Exercise, for lifter: Lifter, sets: [SetRecord]) -> Result? {
        // The dataset's bodyweight-load convention needs separate verification for dips and pull-ups.
        guard exercise.load == .total, let slug = exercise.benchmark, let body = lifter.bodyweight, body > 0,
              let comparison = lifter.comparison, let source,
              let classes = source.responses.first(where:{ $0.lift == slug && $0.sex == comparison.rawValue })?.gym?.weight_classes
        else { return nil }
        let kilos = body / 2.2046226218
        guard let cohort = classes.first(where: { group in
            if group.weight_class.contains("+") { return true }
            return kilos <= (Double(group.weight_class.replacingOccurrences(of:"kg",with:"")) ?? 0)
        }), cohort.sample_size >= 50 else { return nil }
        guard let estimate = sets.filter({ $0.reps <= 10 && $0.pounds > 0 })
            .map({ $0.reps == 1 ? $0.pounds : $0.pounds * (1 + Double($0.reps) / 30) }).max()
        else { return nil }
        guard tiers.allSatisfy({ cohort.percentiles[$0.0] != nil }) else { return nil }
        let tier = tiers.last(where: { estimate >= (cohort.percentiles[$0.0] ?? .infinity) })?.1 ?? "Working toward Beginner"
        let next = tiers.first { estimate < (cohort.percentiles[$0.0] ?? .infinity) }
        return .init(tier:tier,next:next?.1,gap:next.flatMap { cohort.percentiles[$0.0] }.map { $0 - estimate },
                     estimate:estimate,count:cohort.sample_size)
    }
}
