import Foundation

enum MealGroup: String, Codable, CaseIterable, Identifiable {
    case breakfast = "Breakfast", lunch = "Lunch", dinner = "Dinner", snacks = "Snacks"
    var id: Self { self }
}
struct Nutrients: Codable, Hashable {
    var energy: Double? = nil
    var protein: Double? = nil
    var carbohydrates: Double? = nil
    var fat: Double? = nil
    var fiber: Double? = nil
    var calcium: Double? = nil
    var iron: Double? = nil
    var sodium: Double? = nil

    static let fields: [(String, String, WritableKeyPath<Self, Double?>)] = [
        ("Calories", "kcal", \.energy), ("Protein", "g", \.protein), ("Carbs", "g", \.carbohydrates),
        ("Fat", "g", \.fat), ("Fiber", "g", \.fiber), ("Calcium", "mg", \.calcium),
        ("Iron", "mg", \.iron), ("Sodium", "mg", \.sodium)
    ]
    func scaled(by factor: Double) -> Self {
        var result = self
        for (_, _, key) in Self.fields { result[keyPath: key] = self[keyPath: key].map { $0 * factor } }
        return result
    }
}
struct Food: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var brand = ""
    var source = "Manual entry"
    var gramsPerServing: Double
    var values: Nutrients
}
struct Ingredient: Codable, Identifiable, Hashable {
    var id = UUID()
    var food: Food
    var grams: Double
    var nutrients: Nutrients { food.values.scaled(by: grams / food.gramsPerServing) }
}
struct SavedMeal: Codable, Identifiable {
    var id = UUID()
    var name: String
    var group: MealGroup
    var ingredients: [Ingredient]
    var daily = false
    var scheduleStart: Date? = nil
}
struct DiaryEntry: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var name: String
    var group: MealGroup
    var ingredients: [Ingredient]
    var scheduledMeal: UUID? = nil
}
struct NutritionGoals: Codable {
    var fixedCalories: Double? = nil
    var maintenance: Double? = nil
    var deficit = 0.0
    var addExercise = false
    var protein: Double? = nil
    var carbohydrates: Double? = nil
    var fat: Double? = nil
    func energy(activeEnergy: Double?) -> Double? {
        if let fixedCalories { return fixedCalories }
        guard let maintenance else { return nil }
        return max(0, maintenance - deficit + (addExercise ? (activeEnergy ?? 0) : 0))
    }
}
enum NutritionMath {
    static func totals(_ ingredients: [Ingredient]) -> (values: Nutrients, incomplete: Set<String>) {
        var result = Nutrients()
        var incomplete = Set<String>()
        let nutrients = ingredients.map(\.nutrients)
        for (label, _, key) in Nutrients.fields {
            let amounts = nutrients.compactMap { $0[keyPath:key] }
            if amounts.count != nutrients.count { incomplete.insert(label) }
            result[keyPath:key] = amounts.isEmpty && !ingredients.isEmpty ? nil : amounts.reduce(0, +)
        }
        return (result, incomplete)
    }
}
