import Foundation
import SwiftUI
import UniformTypeIdentifiers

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
        let tiers = [("p10","Beginner"),("p25","Novice"),("p50","Intermediate"),("p75","Advanced"),("p95","Elite")]
        guard tiers.allSatisfy({ cohort.percentiles[$0.0] != nil }) else { return nil }
        let tier = tiers.last(where: { estimate >= (cohort.percentiles[$0.0] ?? .infinity) })?.1 ?? "Working toward Beginner"
        let next = tiers.first { estimate < (cohort.percentiles[$0.0] ?? .infinity) }
        return .init(tier:tier,next:next?.1,gap:next.flatMap { cohort.percentiles[$0.0] }.map { $0 - estimate },
                     estimate:estimate,count:cohort.sample_size)
    }
}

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

struct CastleView: View {
    @Environment(GymStore.self) private var store
    var body: some View {
        let visits = store.data.lifters.reduce(0) { $0 + min(3, Programming.weeklyVisits(store.completed, lifter:$1.id)) }
        let gate = store.data.upgrades.contains("gate")
        let tower = store.data.upgrades.contains("tower")
        let milestones = store.data.lifters.map { lifter in
            let count = store.completed.filter { $0.lifter == lifter.id }.count
            return (lifter, count)
        }
        let earned = store.data.earnedExerciseBanners ?? []
        List {
            Section {
                CastleArt(gate:gate, tower:tower, banners: min(4, earned.count + milestones.filter { $0.1 >= 3 }.count))
                    .frame(height:225).listRowInsets(EdgeInsets())
                LabeledContent("Weekly defense", value:"\(visits) / 6 visits")
                ProgressView(value: Double(visits), total:6)
                if visits >= 6 { Label("The castle is defended this week", systemImage:"shield.fill") }
            }
            Section("Construction") {
                LabeledContent("Gatehouse", value: gate ? "Built" : "Front entrance · 3 visits")
                if !gate {
                    Button("Build gatehouse") { _ = store.change { $0.upgrades.insert("gate") } }.disabled(visits < 3)
                }
                LabeledContent("East tower", value: tower ? "Built" : "East wall · 6 visits")
                if !tower {
                    Button("Build east tower") { _ = store.change { $0.upgrades.insert("tower") } }.disabled(!gate || visits < 6)
                }
            }
            Section("Milestones") {
                ForEach(earned) { banner in
                    Label("\(banner.lifter) · \(banner.exercise) · \(banner.tier)", systemImage:"flag.fill")
                        .foregroundStyle(.purple)
                }
                ForEach(milestones, id:\.0.id) { lifter, count in
                    Label("\(lifter.name) · First 3 workouts", systemImage: count >= 3 ? "flag.fill" : "flag")
                        .foregroundStyle(count >= 3 ? Color.purple : Color.secondary)
                    if count < 3 { Text("\(3 - count) workouts to earn this banner").font(.app(.caption)).foregroundStyle(.secondary) }
                }
                ForEach(store.data.lifters) { lifter in
                    let slots = store.completed.filter { $0.lifter == lifter.id }.flatMap(\.slots)
                    ForEach(Programming.exercises.filter { $0.benchmark != nil }) { exercise in
                        if let grade = StrengthBenchmarks.rate(exercise, for:lifter,
                                                               sets:slots.filter { $0.exercise.id == exercise.id }.flatMap(\.sets)) {
                            if let next = grade.next, let gap = grade.gap {
                                Label("\(lifter.name) · \(exercise.name) · \(next)", systemImage:"flag")
                                    .foregroundStyle(.secondary)
                                Text("\(gap.formatted(.number.precision(.fractionLength(0...1)))) lb to go")
                                    .font(.app(.caption)).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Castle")
        .onAppear { refreshBanners() }
    }
    private func refreshBanners() {
        let existing = store.data.earnedExerciseBanners ?? []
        var ids = Set(existing.map(\.id))
        var discovered: [ExerciseBanner] = []
        for lifter in store.data.lifters {
            let slots = store.completed.filter { $0.lifter == lifter.id }.flatMap(\.slots)
            for exercise in Programming.exercises where exercise.benchmark != nil {
                guard let result = StrengthBenchmarks.rate(exercise, for:lifter,
                    sets:slots.filter { $0.exercise.id == exercise.id }.flatMap(\.sets)),
                      result.tier != "Working toward Beginner" else { continue }
                let id = [lifter.id.uuidString, exercise.id, result.tier].joined(separator:":")
                if ids.insert(id).inserted {
                    discovered.append(.init(id:id,exercise:exercise.name,lifter:lifter.name,tier:result.tier))
                }
            }
        }
        if !discovered.isEmpty { store.change { $0.earnedExerciseBanners = existing + discovered } }
    }
}

struct CastleArt: View {
    var gate: Bool
    var tower: Bool
    var banners: Int
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
                CGRect(x:x*w,y:y*h,width:width*w,height:height*h)
            }
            let background = Path(CGRect(origin:.zero,size:size))
            context.fill(background, with:.linearGradient(.init(colors:[.init(red:0.12,green:0.09,blue:0.19),.init(red:0.48,green:0.29,blue:0.34)]),
                                                          startPoint:.zero,endPoint:CGPoint(x:0,y:h)))
            context.fill(Path(ellipseIn:rect(0.77,0.10,0.10,0.15)),with:.color(.orange.opacity(0.75)))
            let stone = Color(red:0.69,green:0.59,blue:0.58)
            func block(_ box:CGRect, built:Bool) {
                let shape=Path(roundedRect:box,cornerRadius:3)
                context.fill(shape,with:.color(built ? stone : stone.opacity(0.13)))
                context.stroke(shape,with:.color(.white.opacity(0.65)),style:.init(lineWidth:1.4,dash:built ? [] : [6,4]))
            }
            block(rect(0.21,0.46,0.57,0.39), built:true)
            block(rect(0.13,0.27,0.15,0.58), built:true)
            block(rect(0.72,0.27,0.15,0.58), built:tower)
            block(rect(0.43,0.61,0.16,0.24), built:gate)
            context.fill(Path(roundedRect:rect(0.475,0.71,0.07,0.14),cornerRadius:8), with:.color(.black.opacity(0.62)))
            for i in 0..<4 {
                let x = 0.30 + Double(i) * 0.117
                let color: Color = i < banners ? (i.isMultiple(of:2) ? .purple : .orange) : .gray.opacity(0.55)
                var flag = Path()
                flag.move(to:CGPoint(x:x*w,y:0.49*h))
                flag.addLines([CGPoint(x:(x+0.06)*w,y:0.49*h),CGPoint(x:(x+0.06)*w,y:0.65*h),
                               CGPoint(x:(x+0.03)*w,y:0.69*h),CGPoint(x:x*w,y:0.65*h)])
                flag.closeSubpath()
                context.fill(flag, with:.color(color))
            }
        }.accessibilityLabel("Castle. Gatehouse \(gate ? "built" : "planned"), east tower \(tower ? "built" : "planned"). \(banners) earned banners.")
    }
}
