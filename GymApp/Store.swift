import Foundation
import Observation

struct GymData: Codable {
    var owner: UUID? = nil
    var syncAccount: String? = nil
    var lifters: [Lifter] = []
    var workouts: [Workout] = []
    var diary: [DiaryEntry] = []
    var meals: [SavedMeal] = []
    var goals = NutritionGoals()
    var upgrades: Set<String> = []
    var earnedExerciseBanners: [ExerciseBanner]? = nil
    var skippedMeals: [UUID: [Date]] = [:]
    var recoverySuggestions = false
    var completedFoodDays: [Date]? = nil
}

@Observable @MainActor
final class GymStore {
    private(set) var data = GymData()
    private let file: URL
    private var readable = true
    var error: String?

    init(file: URL? = nil) {
        let directory = URL.applicationSupportDirectory
        self.file = file ?? directory.appending(path: "gymapp-data-v1.json")
        guard FileManager.default.fileExists(atPath: self.file.path) else { return }
        do {
            data = try JSONDecoder().decode(GymData.self, from: Data(contentsOf: self.file))
        } catch {
            readable = false
            self.error = "Couldn’t load your saved data. The original file was kept."
        }
    }

    var owner: Lifter? { data.lifters.first { $0.id == data.owner } }
    private var selection: UUID?
    var activeLifter: UUID? {
        get { data.lifters.first { $0.id == selection }?.id ?? data.owner }
        set { selection = newValue }
    }
    var completed: [Workout] { data.workouts.filter { $0.finished != nil } }
    func active(_ lifter: UUID) -> Workout? { data.workouts.first { $0.lifter == lifter && $0.finished == nil } }
    func workout(_ id: UUID) -> Workout? { data.workouts.first { $0.id == id } }

    @discardableResult
    func change(_ update: (inout GymData) -> Void) -> Bool {
        guard readable else { error = "Saved data can’t be opened."; return false }
        do {
            var next = data
            update(&next)
            let manager = FileManager.default
            try manager.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(next).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            data = next
            return true
        } catch {
            self.error = "The change was not saved. Check available storage and try again."
            return false
        }
    }
    func setup(owner name: String, partner: String) {
        change {
            let owner = Lifter(name: name)
            $0.owner = owner.id
            $0.lifters = [owner, Lifter(name: partner)]
        }
    }
    func start(_ day: TrainingDay, lifter: UUID, holdIncrease: Bool = false) -> UUID? {
        guard data.lifters.contains(where: { $0.id == lifter }) else { return nil }
        if let current = active(lifter) { return current.id }
        let session = Workout(lifter: lifter, day: day, started: .now,
                              slots: Programming.plan(day).map { TrainingSlot(exercise: $0) }, holdIncrease: holdIncrease)
        return change { $0.workouts.append(session) } ? session.id : nil
    }
    @discardableResult
    func updateWorkout(_ id: UUID, _ update: (inout Workout) -> Void) -> Bool {
        guard let index = data.workouts.firstIndex(where: { $0.id == id }) else { return false }
        return change { update(&$0.workouts[index]) }
    }
    func addExercise(_ exercise: Exercise, to id: UUID) -> UUID? {
        guard let current = workout(id), current.finished == nil,
              !current.slots.contains(where: { $0.exercise.id == exercise.id }) else { return nil }
        let slot = TrainingSlot(exercise: exercise)
        return updateWorkout(id) { $0.slots.append(slot) } ? slot.id : nil
    }

    func diary(on date: Date) -> [DiaryEntry] {
        data.diary.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
    func pendingMeals(on date: Date) -> [SavedMeal] {
        let calendar = Calendar.current
        let existing = Set(diary(on: date).compactMap(\.scheduledMeal))
        return data.meals.filter { meal in
            guard meal.daily, let start = meal.scheduleStart,
                  calendar.startOfDay(for: start) <= calendar.startOfDay(for: date),
                  calendar.startOfDay(for: date) <= calendar.startOfDay(for: .now),
                  !existing.contains(meal.id) else { return false }
            return !(data.skippedMeals[meal.id] ?? []).contains { calendar.isDate($0, inSameDayAs: date) }
        }
    }
    @discardableResult
    func log(_ meal: SavedMeal, on date: Date, scheduled: Bool = false) -> Bool {
        if scheduled, !pendingMeals(on: date).contains(where: { $0.id == meal.id }) { return false }
        return change {
            $0.diary.append(DiaryEntry(date: date, name: meal.name, group: meal.group,
                                       ingredients: meal.ingredients, scheduledMeal: scheduled ? meal.id : nil))
        }
    }
}
