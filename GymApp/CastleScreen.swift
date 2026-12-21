import SwiftUI

private typealias Ink = CastlePalette

struct CastleView: View {
    @Environment(GymStore.self) private var store
    @Environment(\.dynamicTypeSize) private var type
    @State private var selected: Structure = .gate
    @State private var building: Structure?
    @State private var buildStart = Date.distantPast
    @State private var expanded = false
    @State private var today = Date.now
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let snapshot = CastleSnapshot(data: store.data, now: today)
        ScrollView {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Castle").font(.app(.largeTitle)).accessibilityAddTraits(.isHeader)
                        Text("Growing together · \(snapshot.bannerCount) banners earned").font(.app(.subheadline))
                    }
                    Spacer()
                    if let owner = store.owner {
                        NavigationLink {
                            SettingsView(owner: owner)
                        } label: {
                            Image(systemName: "person").frame(width: 44, height: 44)
                                .overlay(Circle().stroke(Ink.gold))
                        }.accessibilityLabel("Settings")
                    }
                }.padding(.horizontal, 20)
                scene(snapshot)
                if type.isAccessibilitySize {
                    ForEach(Structure.allCases) { pin($0, snapshot) }
                }
                panel(snapshot)
            }.padding(.vertical, 12)
        }
        .castleBackground()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            today = .now
            refreshBanners()
        }
        .onChange(of: phase) { if phase == .active { today = .now } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in today = .now }
    }

    private func refreshBanners() {
        let found = CastleSnapshot(data: store.data).discoveries
        if !found.isEmpty {
            store.change { $0.earnedExerciseBanners = ($0.earnedExerciseBanners ?? []) + found }
        }
    }

    private func scene(_ snapshot: CastleSnapshot) -> some View {
        GeometryReader { geometry in
            let scale = geometry.size.width / 360
            SceneClock { time, date in
                let progress = min(1, max(0, (date?.timeIntervalSince(buildStart) ?? 1) / 0.8))
                ZStack {
                    Canvas { context, _ in
                        context.scaleBy(x: scale, y: scale)
                        Diorama(context: context, time: time).castle(snapshot, building: building, progress: progress)
                    }.accessibilityHidden(true)
                    if !type.isAccessibilitySize {
                        ForEach(Structure.allCases) { item in
                            let anchor = item == .gate ? Diorama.point(7.45,7.5,3.8) : Diorama.point(8,2.2,7)
                            let x = item == .gate ? anchor.x - 54 : anchor.x - 8
                            let y = item == .gate ? anchor.y - 26 : anchor.y - 38
                            Path { path in
                                path.move(to: CGPoint(x: anchor.x * scale, y: anchor.y * scale))
                                path.addLine(to: CGPoint(x: x * scale, y: y * scale))
                            }.stroke(Ink.gold, lineWidth: 1.5).accessibilityHidden(true)
                            pin(item, snapshot).position(x: x * scale, y: y * scale)
                        }
                    }
                }
                .offset(x: 2*sin(time*0.36), y: 2*cos(time*0.45))
            }
        }
        .aspectRatio(360.0/370.0, contentMode: .fit)
        .frame(maxWidth: 520)
    }

    private func pin(_ item: Structure, _ snapshot: CastleSnapshot) -> some View {
        let built = snapshot.built.contains(item.id)
        return Button { selected = item } label: {
            Label(item.title, systemImage: built ? "checkmark" : "hammer")
                .font(.app(.footnote)).padding(.horizontal, 10).frame(minHeight: 44)
                .background(selected == item ? Ink.gold : Ink.panel, in: Capsule())
                .foregroundStyle(selected == item ? Ink.night : Ink.cream)
                .overlay(Capsule().stroke(Ink.gold, style: StrokeStyle(lineWidth: 1.5, dash: built ? [] : [4,3])))
        }
        .accessibilityValue(built ? "Built" : "Planned")
        .accessibilityAddTraits(selected == item ? .isSelected : [])
    }

    private func panel(_ snapshot: CastleSnapshot) -> some View {
        let done = snapshot.built.contains(selected.id)
        return VStack(alignment: .leading, spacing: 12) {
            LabeledContent {
                Label(done ? "Built" : "Planned", systemImage: done ? "checkmark.circle" : "hammer")
                    .foregroundStyle(Ink.gold).font(.app(.footnote))
            } label: { Text(selected.title).font(.app(.title2)) }
            Text(snapshot.requirement(selected)).font(.app(.subheadline))
            if !done {
                Button("Build \(selected.title.lowercased())") {
                    let current = CastleSnapshot(data: store.data)
                    guard current.canBuild(selected) else { today = .now; return }
                    if store.change({ $0.upgrades.insert(selected.id) }) {
                        building = selected
                        buildStart = .now
                    }
                }.frame(minHeight: 44).disabled(!snapshot.canBuild(selected))
            }
            LabeledContent("Weekly defense", value: "\(snapshot.visits) / 6 visits")
            ProgressView(value: Double(snapshot.visits), total: 6).accessibilityLabel("Weekly defense")
            if snapshot.defended { Label("Defended this week", systemImage: "shield.fill") }
            NavigationLink {
                TrophyRoom(snapshot: snapshot)
            } label: {
                Text("Visit the trophy room").font(.app(.headline)).foregroundStyle(Ink.night)
                    .frame(maxWidth: .infinity, minHeight: 48).background(Ink.gold, in: Capsule())
            }
            DisclosureGroup("Milestones", isExpanded: $expanded) {
                ForEach(snapshot.people) { person in
                    VStack(alignment: .leading, spacing: 9) {
                        Text(person.name).font(.app(.headline))
                        Label("First 3 workouts · \(min(3,person.workouts))/3",
                              systemImage: person.workouts >= 3 ? "flag.fill" : "flag")
                        ForEach(person.banners) { banner in
                            Label("\(banner.exercise) · \(banner.tier)", systemImage: "flag.fill")
                                .foregroundStyle(Ink.gold)
                        }
                        ForEach(person.next, id: \.self) { next in
                            Label(next, systemImage: "flag").foregroundStyle(Ink.cream.opacity(0.8))
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                }
            }.frame(minHeight: 44)
        }.castlePanel()
    }
}

extension View {
    func castlePanel() -> some View {
        padding(18).background(Ink.panel, in: RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(Ink.gold.opacity(0.55)))
            .padding(.horizontal, 12)
    }

    func castleBackground() -> some View {
        foregroundStyle(Ink.cream).tint(Ink.gold)
            .background(LinearGradient(colors: [Ink.night, Ink.dusk, Ink.night],
                                       startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            .toolbarBackground(Ink.night, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
    }
}
