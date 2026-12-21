import Foundation
@main struct Smoke {
    @MainActor static func main() throws {
        var calendar = Calendar(identifier:.iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT:0)!
        let a = Date(timeIntervalSince1970: 1_797_532_800)
        let b = calendar.date(byAdding:.weekOfYear,value:1,to:a)!
        let anchors = Set(["db-bench","pull-up","dip","squat","bridge"])
        for date in [a,b] {
            let week = TrainingDay.allCases.flatMap { Programming.plan($0,on:date,calendar:calendar) }
            precondition(anchors.isSubset(of: Set(week.map(\.id))))
            precondition([Movement.squat,.bridge,.curl].allSatisfy { role in Programming.plan(.lower,on:date,calendar:calendar).contains { $0.movement == role } })
        }
        precondition(Programming.plan(.upper,on:a,calendar:calendar) != Programming.plan(.upper,on:b,calendar:calendar))
        let lifter = UUID(), friend = UUID()
        let exercise = Programming.exercises.first { $0.id == "db-bench" }!
        let good = SetRecord(pounds:25,reps:12,effort:.appropriate)
        let entry = Workout(lifter:lifter,day:.upper,started:a,finished:a.addingTimeInterval(2400),
                            slots:[.init(exercise:exercise,sets:[good,good,good])])
        let fit = WorkoutFile(entry)!
        precondition(fit.bytes[8..<12] == Data(".FIT".utf8) && WorkoutFile.crc(fit.bytes) == 0)
        if let path = ProcessInfo.processInfo.environment["SYNTHETIC_FIT"] {
            try fit.bytes.write(to: URL(fileURLWithPath: path))
        }
        let target = Programming.target(for:exercise,history:[entry],lifter:lifter)
        precondition(target.pounds == 27.5 && target.reps == exercise.lowReps)
        precondition(Programming.target(for:exercise,history:[entry],lifter:friend).pounds == nil)
        precondition(Programming.target(for:exercise,history:[entry],lifter:lifter,holdIncrease:true).pounds == 25)
        precondition(Programming.weeklyVisits([entry,entry],lifter:lifter,now:a,calendar:calendar) == 1)
        var extra = entry
        extra.id = UUID()
        extra.slots[0].exercise.sets += 1
        extra.slots[0].sets.append(.init(pounds: 5, reps: 4, effort: .hard))
        let pull = Programming.exercises.first { $0.id == "pull-up" }!
        extra.slots.append(TrainingSlot(exercise: pull, sets: [good, good]))
        precondition(Programming.target(for: exercise, history: [extra], lifter: lifter).pounds == 27.5)
        let volume = Programming.dailyTotals(exercise, history: [entry, extra], lifter: lifter, calendar: calendar)
        precondition(volume.count == 1 && volume[0].value == 1820)
        precondition(Programming.dailyTotals(pull, history: [extra], lifter: lifter).first?.value == 24)
        let drink = #"{"code":"123","product_name":"Test","serving_quantity_unit":"ml","serving_quantity":"250","nutriments":{"energy_100g":418.4,"proteins_serving":"6","sodium_100g":0.05}}"#
        let liquid = try JSONDecoder().decode(CatalogProduct.self, from: Data(drink.utf8)).food!
        precondition(liquid.portionUnit == "ml" && liquid.gramsPerServing == 250 && liquid.values.protein == 6)
        precondition(abs(liquid.values.energy! - 250) < 0.001 && liquid.values.sodium == 125)
        let empty = try JSONDecoder().decode(CatalogProduct.self, from: Data(#"{"code":"456","product_name":"Test"}"#.utf8))
        precondition(empty.food!.empty)
        let food = Food(id:"synthetic",name:"Synthetic",gramsPerServing:100,values:.init(energy:100,protein:10))
        let entryA = Ingredient(food:food,grams:150)
        precondition(entryA.nutrients.protein == 15)
        let totals = NutritionMath.totals([entryA])
        precondition(totals.values.energy == 150 && totals.incomplete.contains("Iron") && !totals.incomplete.contains("Protein"))
        precondition(NutritionGoals(maintenance:2100,deficit:250,addExercise:true).energy(activeEnergy:180) == 2030)
        precondition(NutritionGoals(fixedCalories:1900,maintenance:2100,deficit:250,addExercise:true).energy(activeEnergy:180) == 1900)
        let goals = NutritionGoals(maintenance: 1800, addExercise: true, proteinPercent: 30, carbPercent: 40, fatPercent: 30)
        let macros = goals.targets(activeEnergy: 200)
        precondition(goals.validPercentages && macros.protein == 150 && macros.carbohydrates == 200 && macros.fat!.rounded() == 67)
        precondition(NutrientFormat.text(123.7, "Calories") == "124")
        func status(_ kind: NutrientRule.Kind, _ amount: Double, complete: Bool = true, missing: Bool = false) -> NutrientRule.Status {
            NutrientRule(kind: kind).status(value: amount, goal: 100, complete: complete, missing: missing)
        }
        precondition(status(.minimum, 100) == .green && status(.minimum, 75) == .yellow && status(.minimum, 74) == .red)
        precondition(status(.maximum, 100) == .green && status(.maximum, 115) == .yellow && status(.maximum, 116) == .red)
        precondition(status(.range, 90) == .green && status(.range, 110) == .green)
        precondition(status(.range, 80) == .yellow && status(.range, 120) == .yellow)
        precondition(status(.range, 79) == .red && status(.range, 121) == .red)
        precondition(status(.minimum, 70, complete: false) == .remaining(30))
        precondition(status(.range, 90, missing: true) == .neutral && status(.maximum, 116, missing: true) == .red)
        let watch = WorkoutEnergy(interval: .init(start: a, duration: 100), kcal: 73, strava: false)
        let copy = WorkoutEnergy(interval: .init(start: a.addingTimeInterval(40), duration: 110), kcal: 110, strava: true)
        let separate = WorkoutEnergy(interval: .init(start: a.addingTimeInterval(41), duration: 100), kcal: 45, strava: false)
        precondition(WorkoutEnergy.total([copy, watch]) == 73 && WorkoutEnergy.total([watch, separate]) == 118)
        precondition(WorkoutEnergy.total([]) == nil)
        if let path = ProcessInfo.processInfo.environment["LEGACY_FIXTURE"] {
            let legacy = GymStore(file: URL(fileURLWithPath: path))
            precondition(legacy.error == nil && legacy.owner?.name == "Test" && legacy.owner?.theme == nil)
            precondition(legacy.active(legacy.owner!.id)?.slots.first?.exercise.id == "db-bench")
            let oldFood = legacy.data.diary.first?.ingredients.first?.food
            precondition(oldFood?.portionUnit == "g" && oldFood?.values.protein == 2.75)
            precondition(legacy.data.goals.protein == 110 && legacy.data.goals.rules == nil)
            print("Passed v1 save compatibility.")
        }
        let file = FileManager.default.temporaryDirectory.appending(path:"gymapp-smoke-" + UUID().uuidString + ".json")
        defer { try? FileManager.default.removeItem(at:file) }
        let store = GymStore(file:file)
        store.setup(owner:"Test owner",partner:"Test partner")
        let person = store.owner!.id
        let session = store.start(.upper,lifter:person)!
        precondition(store.start(.lower,lifter:person) == session)
        precondition(store.updateWorkout(session){ $0.slots[0].sets.append(good) })
        let squat = Programming.exercises.first { $0.id == "squat" }!
        precondition(store.addExercise(squat, to: session) != nil && store.addExercise(squat, to: session) == nil)
        let resumed = GymStore(file:file)
        precondition(resumed.active(person)?.logged == 1)
        precondition(resumed.active(person)?.slots.first?.sets.first?.pounds == 25)
        let recurring = SavedMeal(name:"Fixture meal",group:.snacks,ingredients:[entryA],daily:true,scheduleStart:.now)
        precondition(resumed.change { $0.meals.append(recurring) })
        precondition(resumed.pendingMeals(on:.now).count == 1 && resumed.diary(on:.now).isEmpty)
        precondition(resumed.log(recurring,on:.now,scheduled:true))
        precondition(!resumed.log(recurring,on:.now,scheduled:true))
        precondition(resumed.pendingMeals(on:.now).isEmpty && resumed.diary(on:.now).count == 1)
        #if EXTENDED
        try checkCastleAndSync(entry, friend: friend, store: resumed)
        #endif
        print("Passed persistence, active session resume and recurring meal deduplication.")
        print("Passed weekly variety, five anchors, coverage, distinct lifter targets, overload, attendance, servings, unknown nutrients and exercise credit.")
    }
}

#if EXTENDED
@MainActor private func checkCastleAndSync(_ entry: Workout, friend: UUID, store: GymStore) throws {
    let household = UUID()
    let member = SyncAPI.Member(user_id: entry.lifter, household_id: household, display_name: "Test owner")
    let partner = SyncAPI.Member(user_id: friend, household_id: household, display_name: "Test partner")
    precondition(store.bindSync(owner: member, partner: partner, host: "example.invalid"))
    precondition(store.owner?.id == entry.lifter && store.active(entry.lifter) != nil)
    var linked = entry
    linked.healthID = UUID()
    linked.slots[0].exercise.sets = 4
    let row = SyncAPI.Remote(workout: linked, household: household)!
    let bytes = try JSONEncoder().encode(row)
    let restored = try JSONDecoder().decode(SyncAPI.Remote.self, from: bytes)
    precondition(restored.session.healthID == nil && restored.session.slots[0].exercise.sets == 4)
    precondition(restored.session.id == linked.id && restored.session.logged == linked.logged)
    for _ in 0..<2 { precondition(store.mergeSynced([restored.session])) }
    precondition(store.completed.count == 1 && store.addExercise(Programming.exercises[5], to: linked.id) == nil)

    var state = store.data
    state.workouts = []
    let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 12))!
    for lifter in state.lifters {
        for day in 0..<4 {
            var workout = entry
            workout.id = UUID()
            workout.lifter = lifter.id
            workout.finished = Calendar.current.date(byAdding: .day, value: -day, to: now)
            state.workouts.append(workout)
        }
    }
    state.earnedExerciseBanners = ["old","new"].map {
        ExerciseBanner(id: $0, exercise: "Barbell squat", lifter: member.display_name, tier: "Novice")
    }
    let castle = CastleSnapshot(data: state, now: now)
    precondition(castle.visits == 6 && castle.defended && castle.people.first?.banners.count == 1)
    precondition(castle.canBuild(.gate) && !castle.canBuild(.tower))
    state.upgrades.insert("gate")
    let built = CastleSnapshot(data: state, now: now)
    precondition(built.canBuild(.tower) && built.zones.flatMap(\.trophies).count == 9)
    precondition(built.zones[0].count == 2 && built.zones[1].count == 1 && built.zones[2].count == 2)
    print("Passed first pairing, private Health ID removal, workout round-trip, repeated merge, castle and trophies.")
}
#endif
