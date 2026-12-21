import SwiftUI

struct NutritionTargetsView: View {
    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: NutritionGoals
    @State private var adjusted: Bool
    @State private var percentages: Bool
    let energy: Double?

    init(initial: NutritionGoals, energy: Double?) {
        _draft = State(initialValue: initial)
        _adjusted = State(initialValue: initial.fixedCalories == nil && initial.maintenance != nil)
        _percentages = State(initialValue: initial.proteinPercent != nil)
        self.energy = energy
    }

    private var goals: NutritionGoals {
        var result = draft
        if adjusted { result.fixedCalories = nil }
        else {
            result.maintenance = nil
            result.addExercise = false
        }
        if !percentages {
            result.proteinPercent = nil
            result.carbPercent = nil
            result.fatPercent = nil
        }
        return result
    }

    private var problem: String? {
        if adjusted && (draft.maintenance ?? 0) <= draft.deficit { return "Enter maintenance above the deficit." }
        if percentages && (!draft.validPercentages || (goals.energy(activeEnergy: energy) ?? 0) <= 0) {
            return "Set a calorie target and enter three percentages totaling 100."
        }
        if (draft.rules ?? [:]).values.contains(where: { !$0.valid }) { return "Check the order of the status limits." }
        return nil
    }

    var body: some View {
        Form {
            Section("Calories") {
                Toggle("Use maintenance estimate", isOn: $adjusted)
                if adjusted {
                    NumberField("Maintenance (kcal)", value: $draft.maintenance, nutrient: "Calories")
                    NumberField("Deficit (kcal)", value: $draft.deficit, nutrient: "Calories")
                    Toggle("Add exercise energy", isOn: $draft.addExercise)
                    Text("Enable only when maintenance excludes this exercise.").font(.app(.footnote))
                } else {
                    NumberField("Daily target (kcal)", value: $draft.fixedCalories, nutrient: "Calories")
                }
            }
            Section("Macros") {
                Picker("Macro units", selection: $percentages) {
                    Text("Grams").tag(false)
                    Text("% of calories").tag(true)
                }
                if percentages {
                    NumberField("Protein (%)", value: $draft.proteinPercent)
                    NumberField("Carbs (%)", value: $draft.carbPercent)
                    NumberField("Fat (%)", value: $draft.fatPercent)
                    let preview = goals.targets(activeEnergy: energy)
                    ForEach(1..<4, id: \.self) { i in
                        let (name, _, key) = Nutrients.fields[i]
                        if let grams = preview[keyPath: key] {
                            LabeledContent(name, value: NutrientFormat.text(grams, name) + " g")
                        }
                    }
                } else {
                    NumberField("Protein (g)", value: $draft.protein)
                    NumberField("Carbs (g)", value: $draft.carbohydrates)
                    NumberField("Fat (g)", value: $draft.fat)
                }
            }
            Section("Targets and status limits") {
                ForEach(Nutrients.fields.indices, id: \.self) { i in
                    let (name, unit, key) = Nutrients.fields[i]
                    let value = goals.targets(activeEnergy: energy)[keyPath: key]
                    DisclosureGroup {
                        RuleEditor(name: name, unit: unit, editableTarget: i >= 4,
                                   rule: Binding(get: { draft.rule(name) }, set: { rule in
                            var rules = draft.rules ?? [:]
                            rules[name] = rule
                            draft.rules = rules
                        }))
                    } label: {
                        LabeledContent(name, value: value.map { NutrientFormat.text($0, name) + " " + unit } ?? "Unset")
                    }
                }
            }
            if let problem { Text(problem) }
            Button("Save targets") {
                if problem == nil && store.change({ $0.goals = goals }) { dismiss() }
            }.disabled(problem != nil)
        }.navigationTitle("Daily targets")
    }
}

private struct RuleEditor: View {
    let name: String
    let unit: String
    let editableTarget: Bool
    @Binding var rule: NutrientRule

    var body: some View {
        if editableTarget { NumberField("Target (\(unit))", value: $rule.target, nutrient: name) }
        Picker("Goal", selection: Binding(get: { rule.mode }, set: { kind in
            rule = NutrientRule(kind: kind, target: rule.target)
        })) {
            ForEach(NutrientRule.Kind.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
        }
        let symbol = rule.mode == .range ? "±" : rule.mode == .minimum ? "≥" : "≤"
        Group {
            NumberField("Green \(symbol) %", value: Binding<Double?>(get: { rule.good }, set: { rule.green = $0 }))
            NumberField("Yellow \(symbol) %", value: Binding<Double?>(get: { rule.warning }, set: { rule.yellow = $0 }))
            Text("Beyond yellow is red. Clear a limit to restore its default.").font(.app(.caption))
        }.id(rule.mode)
    }
}

struct NumberField: View {
    let label: String
    @Binding var value: Double?
    let nutrient: String
    @State private var input: String?

    init(_ label: String, value: Binding<Double?>, nutrient: String = "") {
        self.label = label
        _value = value
        self.nutrient = nutrient
    }
    init(_ label: String, value: Binding<Double>, nutrient: String = "") {
        self.init(label, value: Binding<Double?>(get: { value.wrappedValue },
                                                set: { value.wrappedValue = $0 ?? 0 }), nutrient: nutrient)
    }
    var body: some View {
        LabeledContent(label) {
            TextField("Unset", text: Binding(get: {
                input ?? value.map { NutrientFormat.text($0, nutrient) } ?? ""
            }, set: { text in
                input = text
                let parsed = Double(text.replacingOccurrences(of: ",", with: "."))
                value = parsed.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
            }))
            .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
            .accessibilityLabel(label).frame(minWidth: 70, minHeight: 44)
        }
    }
}
