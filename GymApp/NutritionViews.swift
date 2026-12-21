import SwiftUI
import VisionKit

struct NutritionView: View {
    @Environment(GymStore.self) private var store
    @State private var date = Date.now
    @Environment(\.scenePhase) private var phase
    @State private var lastToday = Calendar.current.startOfDay(for: .now)
    @State private var energyDate: Date?
    @State private var kcal: Double?
    private var activeEnergy: Double? { energyDate == date ? kcal : nil }
    var body: some View {
        let entries = store.diary(on: date)
        let totals = NutritionMath.totals(entries.flatMap(\.ingredients))
        let goals = store.data.goals
        List {
            Section {
                DatePicker("Diary date", selection: $date, in: ...Date.now, displayedComponents: .date)
            }
            Section {
                ForEach(0..<4, id: \.self) { i in
                    nutrient(i, totals)
                }
                if let activeEnergy {
                    let included = goals.addExercise && goals.fixedCalories == nil
                    Text("\(NutrientFormat.text(activeEnergy, "Calories")) kcal from Health workouts · \(included ? "Added to target" : "Excluded from target")")
                        .font(.app(.footnote)).foregroundStyle(.secondary)
                } else if energyDate == date {
                    Text("No data. Check Health permissions.").font(.app(.footnote))
                }
                Toggle("Food log complete for this day", isOn: Binding(
                    get: { (store.data.completedFoodDays ?? []).contains { Calendar.current.isDate($0, inSameDayAs: date) } },
                    set: { checked in
                        store.change { data in
                            var days = (data.completedFoodDays ?? []).filter { !Calendar.current.isDate($0, inSameDayAs: date) }
                            if checked { days.append(date) }
                            data.completedFoodDays = days
                        }
                    }
                ))
                NavigationLink("Edit targets") { NutritionTargetsView(initial: goals, energy: activeEnergy) }
                NavigationLink("Nutrient details") {
                    List {
                        ForEach(Nutrients.fields.indices, id: \.self) { index in
                            nutrient(index, totals)
                        }
                    }.navigationTitle("Nutrients")
                }
            } header: { Text("Daily targets") }
            ForEach(MealGroup.allCases) { group in
                Section(group.rawValue) {
                    ForEach(entries.filter { $0.group == group }) { entry in
                        NavigationLink {
                            List(entry.ingredients) { item in
                                LabeledContent(item.food.name, value: "\(NutrientFormat.text(item.grams, "")) \(item.food.portionUnit)")
                            }.navigationTitle(entry.name)
                        } label: {
                            let energy = NutritionMath.totals(entry.ingredients).values.energy
                            LabeledContent(entry.name, value: energy.map { "\(NutrientFormat.text($0, "Calories")) kcal" } ?? "—")
                        }.swipeActions {
                            Button("Remove", role: .destructive) { store.change { $0.diary.removeAll { $0.id == entry.id } } }
                        }
                    }
                    ForEach(store.pendingMeals(on:date).filter { $0.group == group }) { meal in
                        VStack(alignment:.leading, spacing: 10) {
                            Text(meal.name).font(.app(.headline))
                            Text("Scheduled").font(.app(.caption)).foregroundStyle(.secondary)
                            HStack {
                                Button("Log") { store.log(meal, on: date, scheduled: true) }.buttonStyle(.borderedProminent)
                                NavigationLink("Review") { MealEditor(meal: meal, date: date, scheduled: true) }
                                    .buttonStyle(.bordered)
                                Button("Skip") { store.change { $0.skippedMeals[meal.id, default: []].append(date) } }
                                    .buttonStyle(.bordered)
                            }
                        }.padding(.vertical, 4)
                    }
                    NavigationLink("Add food or meal") { AddMealView(group: group, date: date) }
                }
            }
        }
        .navigationTitle("Food")
        .task(id: phase == .active ? date : nil) {
            guard phase == .active else { return }
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: .now)
            if lastToday != today {
                let follow = calendar.isDate(date, inSameDayAs: lastToday)
                lastToday = today
                if follow { date = .now; return }
            }
            let selected = date
            let amount = try? await HealthBridge().dailyEnergy(on: selected)
            guard !Task.isCancelled, date == selected else { return }
            kcal = amount
            energyDate = selected
        }
    }
    private func nutrient(_ index: Int, _ totals: (values: Nutrients, incomplete: Set<String>)) -> some View {
        let (name, unit, key) = Nutrients.fields[index]
        let value = totals.values[keyPath: key]
        let goals = store.data.goals
        let target = goals.targets(activeEnergy: activeEnergy)[keyPath: key]
        let missing = totals.incomplete.contains(name)
        let complete = store.data.completedFoodDays?.contains { Calendar.current.isDate($0, inSameDayAs: date) } == true
        let rule = goals.rule(name)
        let status = rule.status(value: value, goal: target, complete: complete, missing: missing)
        let amount = value.map { (missing ? "At least " : "") + NutrientFormat.text($0, name) } ?? "Unknown"
        let accent: Theme = index == 1 ? .rose : index == 2 ? .teal : .brass
        return VStack(alignment: .leading, spacing: 7) {
            LabeledContent(name, value: amount + (target.map { " / " + NutrientFormat.text($0, name) } ?? "") + " " + unit)
            if let value, let target, target > 0 {
                ProgressView(value: min(1, value / target)).tint(accent.color).accessibilityLabel(name)
            }
            Group {
                switch status {
                case .green: Label("On target", systemImage: "checkmark.circle.fill").foregroundStyle(Theme.onTarget)
                case .yellow: Label("Outside target", systemImage: "exclamationmark.triangle.fill").foregroundStyle(Theme.caution)
                case .red: Label("Outside limits", systemImage: "xmark.octagon.fill").foregroundStyle(Theme.outside)
                case .remaining(let gap): Label("\(NutrientFormat.text(gap, name)) \(unit) to go", systemImage: "clock")
                case .neutral: EmptyView()
                }
                if missing { Text("Some entries have no value").foregroundStyle(.secondary) }
            }.font(.app(.caption))
        }.padding(.vertical, 3)
    }
}

struct AddMealView: View {
    @Environment(GymStore.self) private var store
    var group: MealGroup
    var date: Date
    var body: some View {
        List {
            Section {
                NavigationLink("Find food or scan barcode") {
                    FoodSearchView { ingredient in
                        store.log(.init(name: ingredient.food.name, group: group, ingredients: [ingredient]), on:date)
                    }
                }
                NavigationLink("Create meal") { MealEditor(meal: .init(name:"", group:group, ingredients:[]), date:date) }
            }
            Section("Saved meals") {
                ForEach(store.data.meals) { existing in
                    NavigationLink(existing.name) {
                        MealEditor(meal: existing, date: date)
                    }
                }
            }
        }.navigationTitle(group.rawValue)
    }
}

struct MealEditor: View {
    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var meal: SavedMeal
    var date: Date
    var scheduled = false
    @State private var searching = false
    var body: some View {
        let totals = NutritionMath.totals(meal.ingredients)
        Form {
            Section {
                TextField("Meal name", text: $meal.name)
                Picker("Meal category", selection: $meal.group) {
                    ForEach(MealGroup.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            Section("Ingredients") {
                ForEach($meal.ingredients) { $ingredient in
                    NumberField("\(ingredient.food.name) (\(ingredient.food.portionUnit))", value: $ingredient.grams)
                }.onDelete { meal.ingredients.remove(atOffsets: $0) }
                Button("Add ingredient") { searching = true }
                if let kcal = totals.values.energy {
                    Text("\(NutrientFormat.text(kcal, "Calories")) kcal" +
                         (totals.incomplete.contains("Calories") ? " from known values" : ""))
                }
            }
            Section {
                Toggle("Schedule this meal daily", isOn: $meal.daily)
                Button("Save meal template") {
                    guard valid else { return }
                    if meal.daily && meal.scheduleStart == nil { meal.scheduleStart = .now }
                    if !meal.daily { meal.scheduleStart = nil }
                    if store.change({ data in
                        if let index = data.meals.firstIndex(where: { $0.id == meal.id }) { data.meals[index] = meal }
                        else { data.meals.append(meal) }
                    }) { dismiss() }
                }.disabled(!valid)
                Button("Log this meal") {
                    if valid && store.log(meal, on:date, scheduled:scheduled) { dismiss() }
                }.disabled(!valid)
            } footer: { Text("Logging changes only this entry. Save the template to change future meals.") }
        }
        .navigationTitle("Meal")
        .sheet(isPresented: $searching) {
            NavigationStack {
                FoodSearchView { ingredient in meal.ingredients.append(ingredient); searching = false; return true }
                    .toolbar { Button("Cancel") { searching = false } }
            }
        }
    }
    private var valid: Bool {
        !meal.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !meal.ingredients.isEmpty &&
            meal.ingredients.allSatisfy { $0.grams.isFinite && $0.grams > 0 }
    }
}

struct FoodSearchView: View {
    @Environment(\.dismiss) private var dismiss
    var use: (Ingredient) -> Bool
    @State private var name = ""
    @State private var barcode = ""
    @State private var foods: [Food] = []
    @State private var message: String?
    @State private var loading = false
    @State private var camera = false
    @State private var choice: Food? = nil
    var body: some View {
        List {
            Section {
                TextField("Product name", text: $name).onSubmit { lookup() }
                Button("Search names") { lookup() }.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || loading)
                TextField("UPC or EAN", text: $barcode).keyboardType(.numberPad)
                Button("Find barcode") { lookup(code: barcode) }.disabled(barcode.isEmpty || loading)
                Button("Scan barcode", systemImage: "barcode.viewfinder") {
                    if DataScannerViewController.isSupported && DataScannerViewController.isAvailable { camera = true }
                    else { message = "Camera scanning is unavailable. Use the barcode field or name search." }
                }.disabled(loading)
                Button("Enter food label") {
                    choice = .init(id: UUID().uuidString, name:"", gramsPerServing:100, values:.init())
                }
            }
            if loading { ProgressView("Finding foods") }
            if let message { Text(message).font(.app(.footnote)) }
            ForEach(foods) { food in
                Button {
                    choice = food
                } label: {
                    VStack(alignment:.leading) {
                        Text(food.name)
                        Text([food.brand, food.source].filter { !$0.isEmpty }.joined(separator:" · "))
                            .font(.app(.caption)).foregroundStyle(.secondary)
                    }
                }
            }
            Link("Food data from Open Food Facts", destination: URL(string:"https://world.openfoodfacts.org/")!)
        }
        .navigationTitle("Add food")
        .sheet(isPresented:$camera) {
            NavigationStack {
                BarcodeCamera(onCode: { code in camera = false; barcode = code; lookup(code:code) },
                              onError: { error in camera = false; message = error })
                    .ignoresSafeArea(edges:.bottom).navigationTitle("Scan barcode")
                    .toolbar { Button("Cancel") { camera = false } }
            }
        }
        .sheet(item: $choice) { food in
            NavigationStack {
                FoodPortionView(food: food, grams: food.gramsPerServing) { ingredient in
                    if use(ingredient) { choice = nil; dismiss() }
                }.toolbar { Button("Cancel") { choice = nil } }
            }
        }
    }
    private func lookup(code: String? = nil) {
        guard !loading else { return }
        loading = true
        message = nil
        Task {
            defer { loading = false }
            do {
                let api = FoodLookup()
                if let code { foods = try await api.barcode(code) }
                else { foods = try await api.search(name) }
                if foods.isEmpty { message = "No match. Try another name or enter the food label." }
            } catch { foods = []; message = error.localizedDescription }
        }
    }
}

struct FoodPortionView: View {
    @State var food: Food
    @State var grams: Double
    var save: (Ingredient) -> Void
    var body: some View {
        Form {
            Section("Product") {
                TextField("Name", text: $food.name)
                if !food.brand.isEmpty { LabeledContent("Brand", value: food.brand) }
                Text(food.source).foregroundStyle(.secondary)
                if food.source == "Manual entry" {
                    Picker("Unit", selection: $food.unit) {
                        Text("g").tag(nil as String?)
                        Text("ml").tag(Optional("ml"))
                    }
                }
            }
            Section {
                if food.empty { Text("No nutrition data. Enter it from the label.") }
                NumberField("Serving (\(food.portionUnit))", value: $food.gramsPerServing)
                ForEach(Nutrients.fields.indices, id:\.self) { index in
                    let (name, unit, key) = Nutrients.fields[index]
                    NumberField("\(name) (\(unit))", value: Binding(get: { food.values[keyPath:key] },
                                                                   set: { food.values[keyPath:key] = $0 }), nutrient: name)
                }
            } header: { Text("Editable values per serving") }
            Section("Portion consumed") {
                NumberField("Consumed (\(food.portionUnit))", value: $grams)
                if valid {
                    let actual = food.values.scaled(by: grams / food.gramsPerServing)
                    ForEach(Nutrients.fields.prefix(4).indices, id:\.self) { index in
                        let (name, unit, key) = Nutrients.fields[index]
                        LabeledContent(name, value: actual[keyPath:key].map { "\(NutrientFormat.text($0, name)) \(unit)" } ?? "Unknown")
                    }
                }
                Button("Save portion") { if valid { save(.init(food: food, grams: grams)) } }.disabled(!valid)
            }
        }.navigationTitle("Check serving")
    }
    private var valid: Bool {
        !food.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && grams.isFinite && grams > 0 &&
            food.gramsPerServing.isFinite && food.gramsPerServing > 0
    }
}
