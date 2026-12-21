import SwiftUI
import UniformTypeIdentifiers

struct GymArchive: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws { bytes = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:bytes) }
}

struct SettingsView: View {
    @Environment(GymStore.self) private var store
    let owner: Lifter
    @State private var backup: GymArchive?
    @State private var exporting = false
    var body: some View {
        List {
            Section("Profiles") {
                ForEach(store.data.lifters) { person in
                    NavigationLink(person.name) { ProfileEditor(profile: person) }
                }
            }
            Section("Personal tracking") {
                NavigationLink("Nutrition") { NutritionView() }
                NavigationLink("Sleep") { SleepView() }
                Toggle("Show recovery adjustment option", isOn: Binding(
                    get: { store.data.recoverySuggestions },
                    set: { on in store.change { $0.recoverySuggestions = on } }
                ))
            }
            Section {
                NavigationLink("Workout sync") { SyncView() }
                Button("Export local records") {
                    do {
                        let encoder = JSONEncoder()
                        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                        backup = GymArchive(bytes: try encoder.encode(store.data))
                        exporting = true
                    } catch { store.error = error.localizedDescription }
                }
            } header: { Text("Data") } footer: { Text("This build saves workout and nutrition records on your device.") }
        }
        .navigationTitle("Settings")
        .fileExporter(isPresented: $exporting, document: backup, contentType: .json, defaultFilename: "GymApp records") {
            if case let .failure(error) = $0 { store.error = error.localizedDescription }
        }
    }
}

struct ProfileEditor: View {
    @Environment(GymStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var profile: Lifter
    var body: some View {
        Form {
            Section {
                TextField("Name", text: $profile.name)
                Picker("Accent", selection: $profile.theme) {
                    Text("Automatic").tag(nil as String?)
                    ForEach(Theme.allCases, id: \.self) { theme in
                        Label(theme.rawValue.capitalized, systemImage: "circle.fill")
                            .foregroundStyle(theme.color).tag(Optional(theme.rawValue))
                    }
                }
                NumberField("Bodyweight (lb)", value: $profile.bodyweight)
                Picker("Benchmark comparison", selection: $profile.comparison) {
                    Text("Off").tag(nil as Lifter.Comparison?)
                    ForEach(Lifter.Comparison.allCases,id:\.self) { option in
                        Text(option.rawValue.capitalized).tag(Optional(option))
                    }
                }
            } footer: { Text("The optional comparison fields are used only for exercise ratings.") }
            Button("Save profile") {
                if store.change({ data in
                    guard let index = data.lifters.firstIndex(where: { $0.id == profile.id }) else { return }
                    data.lifters[index] = profile
                }) { dismiss() }
            }.disabled(profile.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
        }.navigationTitle("Profile")
    }
}
