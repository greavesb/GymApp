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
    // The v1 JSON keys retain their names. Both quantities use this same unit.
    var unit: String? = nil
    var portionUnit: String { unit ?? "g" }
    var empty: Bool { Nutrients.fields.allSatisfy { values[keyPath: $0.2] == nil } }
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
    var proteinPercent: Double?
    var carbPercent: Double?
    var fatPercent: Double?
    var rules: [String: NutrientRule]?

    var validPercentages: Bool {
        guard let p = proteinPercent, let c = carbPercent, let f = fatPercent else { return false }
        return [p,c,f].allSatisfy { (0...100).contains($0) } && abs(p + c + f - 100) < 0.000001
    }

    func targets(activeEnergy: Double?) -> Nutrients {
        let calories = energy(activeEnergy: activeEnergy)
        var result = Nutrients(energy: calories, protein: protein, carbohydrates: carbohydrates, fat: fat)
        if let p = proteinPercent, let c = carbPercent, let f = fatPercent {
            result.protein = calories.map { $0 * p / 400 }
            result.carbohydrates = calories.map { $0 * c / 400 }
            result.fat = calories.map { $0 * f / 900 }
        }
        for (name, _, field) in Nutrients.fields.dropFirst(4) {
            result[keyPath: field] = rules?[name]?.target
        }
        return result
    }

    func rule(_ name: String) -> NutrientRule {
        rules?[name] ?? NutrientRule(kind: name == "Protein" || name == "Fiber" ? .minimum :
                                        name == "Sodium" ? .maximum : .range)
    }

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

struct CatalogProduct: Decodable {
    var code: String?
    var product_name: String?
    var brands: String?
    var serving_quantity: DoubleValue?
    var serving_quantity_unit: String?
    var product_quantity_unit: String?
    var nutriments: [String: DoubleValue]?
    var food: Food? {
        guard let code, let product_name, !product_name.isEmpty else { return nil }
        let facts = nutriments ?? [:]
        let servingUnit = serving_quantity_unit?.lowercased()
        let liquid = servingUnit == "ml" || (servingUnit != "g" && product_quantity_unit?.lowercased() == "ml")
        let measured = servingUnit == "g" || servingUnit == "ml" || (liquid && servingUnit == nil)
        let quantity = measured ? serving_quantity?.number : nil
        let hasServing = (quantity ?? 0) > 0
        let amount = hasServing ? (quantity ?? 100) : 100
        func nutrient(_ prefix: String, multiplier: Double = 1) -> Double? {
            if hasServing, let direct = facts[prefix + "_serving"]?.number { return direct * multiplier }
            return facts[prefix + "_100g"]?.number.map { $0 * amount / 100 * multiplier }
        }
        let kcal = nutrient("energy-kcal") ?? nutrient("energy", multiplier: 1 / 4.184)
        return Food(id: "off:" + code, name: product_name, brand: brands ?? "", source: "Open Food Facts",
                    gramsPerServing: amount, values: .init(energy: kcal, protein: nutrient("proteins"),
            carbohydrates: nutrient("carbohydrates"), fat: nutrient("fat"), fiber: nutrient("fiber"),
            calcium: nutrient("calcium", multiplier: 1000), iron: nutrient("iron", multiplier: 1000),
            sodium: nutrient("sodium", multiplier: 1000)), unit: liquid ? "ml" : nil)
    }
}
struct DoubleValue: Decodable {
    var number: Double?
    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer()
        let raw = (try? value.decode(Double.self)) ?? (try? value.decode(String.self)).flatMap(Double.init)
        number = raw.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
    }
}

/// Whole workouts are assigned to their local finish day.
struct WorkoutEnergy {
    var interval: DateInterval
    var kcal: Double?
    var strava: Bool

    static func total(_ samples: [Self]) -> Double? {
        let ordered = samples.filter { $0.interval.duration > 0 }.sorted {
            if $0.strava != $1.strava { return !$0.strava }
            if ($0.kcal == nil) != ($1.kcal == nil) { return $0.kcal != nil }
            return $0.interval.duration > $1.interval.duration
        }
        var unique: [Self] = []
        for sample in ordered {
            let duplicate = unique.contains { other in
                let overlap = sample.interval.intersection(with: other.interval)?.duration ?? 0
                return overlap >= 0.6 * min(sample.interval.duration, other.interval.duration)
            }
            if !duplicate { unique.append(sample) }
        }
        let amounts = unique.compactMap(\.kcal)
        return amounts.isEmpty ? nil : amounts.reduce(0, +)
    }
}

enum NutrientFormat {
    static func text(_ value: Double, _ label: String) -> String {
        let decimals: ClosedRange<Int>
        switch label {
        case "Calories", "Calcium", "Sodium": decimals = 0...0
        case "Iron": decimals = 1...1
        default: decimals = 0...1
        }
        return value.formatted(.number.grouping(.never).precision(.fractionLength(decimals)))
    }
}

struct NutrientRule: Codable {
    enum Kind: String, Codable, CaseIterable { case minimum, maximum, range }
    enum Status: Equatable { case neutral, remaining(Double), green, yellow, red }

    var kind: Kind?
    var target: Double?
    var green: Double?
    var yellow: Double?
    var mode: Kind { kind ?? .range }
    var good: Double { green ?? (mode == .range ? 10 : 100) }
    var warning: Double { yellow ?? (mode == .range ? 20 : mode == .minimum ? 75 : 115) }
    var valid: Bool {
        good >= 0 && warning >= 0 && (mode == .minimum ? warning <= good : good <= warning)
    }

    func status(value: Double?, goal: Double?, complete: Bool, missing: Bool) -> Status {
        guard let value, let goal, goal > 0 else { return .neutral }
        let lower = goal * (mode == .range ? 100 - good : good) / 100
        let upper = goal * (mode == .range ? 100 + good : good) / 100
        if mode != .minimum && value > upper {
            return value <= goal * (mode == .range ? 100 + warning : warning) / 100 ? .yellow : .red
        }
        if missing { return .neutral }
        if mode != .maximum && value < lower {
            if !complete { return .remaining(max(0, goal - value)) }
            return value >= goal * (mode == .range ? 100 - warning : warning) / 100 ? .yellow : .red
        }
        return .green
    }
}
