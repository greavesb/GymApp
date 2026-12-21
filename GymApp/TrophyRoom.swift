import SwiftUI

private typealias Ink = CastlePalette

struct TrophyRoom: View {
    let snapshot: CastleSnapshot
    @Environment(\.dismiss) private var dismiss
    @State private var selection: Int?

    var body: some View {
        let trophies = snapshot.zones.flatMap(\.trophies)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left").frame(width: 44, height: 44)
                            .overlay(Circle().stroke(Ink.gold))
                    }.accessibilityLabel("Back to Castle")
                    VStack(alignment: .leading) {
                        Text("Trophy room").font(.app(.title)).accessibilityAddTraits(.isHeader)
                        Text("\(trophies.filter(\.earned).count) of \(trophies.count) earned across both of you")
                            .font(.app(.subheadline))
                    }
                }.padding(.horizontal)
                gallery(trophies)
                VStack(alignment: .leading, spacing: 12) {
                    if let selection, trophies.indices.contains(selection) {
                        let trophy = trophies[selection]
                        Text(snapshot.zones[selection / 3].title).font(.app(.subheadline)).foregroundStyle(Ink.gold)
                        Text(trophy.title).font(.app(.title2))
                        Label(trophy.earned ? "Earned" : "Locked",
                              systemImage: trophy.earned ? "trophy.fill" : "lock")
                        Text(trophy.detail)
                    } else {
                        Text("Tap a trophy").font(.app(.title2))
                        Text("Choose a plinth to see what you’ve earned and what comes next.")
                    }
                    ForEach(snapshot.zones.indices, id: \.self) { zone in
                        let group = snapshot.zones[zone]
                        Button {
                            selection = zone * 3
                        } label: {
                            HStack {
                                Circle().fill(Ink.zones[zone]).frame(width: 13, height: 13)
                                Text(group.title)
                                Spacer()
                                Text("\(group.count) of \(group.trophies.count)")
                            }.frame(minHeight: 44)
                        }
                    }
                }.castlePanel()
            }.padding(.vertical)
        }
        .castleBackground()
        .toolbar(.hidden, for: .navigationBar)
    }

    private func gallery(_ trophies: [CastleSnapshot.Trophy]) -> some View {
        GeometryReader { geometry in
            let scale = geometry.size.width / 360
            SceneClock { time, _ in
                ZStack {
                    Canvas { context, _ in
                        context.scaleBy(x: scale, y: scale)
                        let scene = Diorama(context: context, time: time)
                        scene.box(0,0,-1,12,12,1,Ink.stone)
                        scene.box(0,0,0,12,0.2,8,Ink.hills)
                        scene.box(0,0,0,0.2,12,8,Ink.hills)
                        for zone in 0..<3 {
                            scene.box(0.4,8.1-Double(zone)*3.8,0,11.2,3.6,0.08,Ink.zones[zone].opacity(0.85))
                        }
                        for i in trophies.indices {
                            scene.plinth(i, trophy: trophies[i], selected: selection == i)
                        }
                    }.accessibilityHidden(true)
                    ForEach(trophies.indices, id: \.self) { index in
                        let trophy = trophies[index]
                        let point = Diorama.center(index)
                        Button { selection = index } label: {
                            Image(systemName: trophy.earned ? "checkmark" : "lock.fill")
                                .font(.app(.caption)).foregroundStyle(Ink.cream)
                                .frame(width: 24, height: 24).background(Ink.panel, in: Circle())
                                .overlay(Circle().stroke(Ink.gold, lineWidth: selection == index ? 3 : 1))
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .accessibilityLabel(snapshot.zones[index / 3].title + ", " + trophy.title)
                        .accessibilityValue((trophy.earned ? "Earned. " : "Locked. ") + trophy.detail)
                        .accessibilityAddTraits(selection == index ? .isSelected : [])
                        .position(x: point.x * scale, y: point.y * scale)
                    }
                }
            }
        }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 520)
    }
}

private extension Diorama {
    static func center(_ index: Int) -> CGPoint {
        point(2.3 + Double(index % 3)*3.8, 9.9 - Double(index / 3)*3.8, 0.8)
    }

    func plinth(_ index: Int, trophy: CastleSnapshot.Trophy, selected: Bool) {
        let x = 1.3 + Double(index % 3)*3.8
        let z = 8.9 - Double(index / 3)*3.8
        let locked = !trophy.earned
        box(x,z,0.1,2,2,1.6,selected ? Ink.gold : Ink.path,planned: locked)
        let h = 1.7
        if trophy.id == "first" || trophy.id == "defense" {
            box(x+0.75,z+0.75,h,0.5,0.5,0.65,Ink.gold,planned: locked)
            box(x+0.35,z+0.65,h+0.65,1.3,0.7,1.4,Ink.gold,planned: locked)
            box(x+0.7,z+1.35,h+1,0.6,0.1,0.7,Ink.shine,planned: locked)
        } else if trophy.id == "gate" || trophy.id == "tower" {
            for offset in [0.2,1.2] { box(x+offset,z+0.7,h,0.6,0.6,1.8,Ink.gold,planned: locked) }
            box(x+0.2,z+0.7,h+1,1.6,0.6,0.4,Ink.shine,planned: locked)
        } else {
            box(x+0.55,z+0.55,h,0.9,0.9,0.22,Ink.gold,planned: locked)
            box(x+0.82,z+0.82,h+0.22,0.36,0.36,0.85,Ink.gold,planned: locked)
            box(x+0.43,z+0.43,h+1,1.14,1.14,0.88,Ink.gold,planned: locked)
            box(x+0.35,z+0.35,h+1.88,1.3,1.3,0.16,Ink.shine,planned: locked)
        }
        if !locked {
            let glint = (1 + cos(time * 2.5 + Double(index))) / 2
            box(x+0.8,z+0.8,h+2.5,0.15,0.15,0.15,Ink.shine.opacity(glint))
        }
    }
}
