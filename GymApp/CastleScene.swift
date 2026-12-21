import SwiftUI

private typealias Ink = CastlePalette

/// A fixed isometric projection for the fallback scene and its interactive overlays.
struct Diorama {
    let context: GraphicsContext
    let time: Double

    static func point(_ x: Double, _ z: Double, _ h: Double) -> CGPoint {
        CGPoint(x: 180 + (x - z) * 14, y: 151 + (x + z) * 8 - h * 16)
    }

    func face(_ points: [CGPoint], _ color: Color, dashed: Bool = false) {
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        context.fill(path, with: .color(dashed ? color.opacity(0.08) : color))
        if dashed {
            context.stroke(path, with: .color(Ink.gold.opacity(0.77 + 0.18 * cos(time * 2))),
                           style: StrokeStyle(lineWidth: 1.2, dash: [3, 2]))
        }
    }

    func box(_ x: Double, _ z: Double, _ h: Double, _ width: Double, _ depth: Double, _ height: Double,
             _ color: Color, planned: Bool = false) {
        let p = Self.point
        let right = x + width, front = z + depth, top = h + height
        let a = p(x,z,top), b = p(right,z,top), c = p(right,front,top), d = p(x,front,top)
        let bottom = p(right,front,h)
        let east = [b,c,bottom,p(right,z,h)]
        let south = [c,d,p(x,front,h),bottom]
        face(east, color, dashed: planned)
        face(south, color, dashed: planned)
        if !planned {
            face(east, Ink.night.opacity(0.26))
            face(south, Ink.night.opacity(0.48))
        }
        face([a,b,c,d], color, dashed: planned)
    }

    func sky() {
        for i in 0..<33 {
            let x = Double((i * 107 + 12) % 360), y = Double((i * 73 + 13) % 175)
            let r = 0.95 + 0.45 * sin(time * 2 + x)
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(Ink.cream))
        }
        context.fill(Path(ellipseIn: CGRect(x: 196, y: 12, width: 37, height: 37)), with: .color(Ink.cream))
        context.fill(Path(ellipseIn: CGRect(x: 192, y: 8, width: 36, height: 36)), with: .color(Ink.gold))
        face([.init(x: -8,y: 292), .init(x: 83,y: 190), .init(x: 206,y: 285), .init(x: 295,y: 185),
              .init(x: 370,y: 254), .init(x: 370,y: 345), .init(x: -8,y: 345)], Ink.hills)
    }

    func castle(_ snapshot: CastleSnapshot, building: Structure?, progress: Double) {
        sky()
        box(0,0,-1,12,12,1,Ink.base)
        box(0,7,0,12,1,0.04,Ink.stone)
        box(8,0,0,1,12,0.06,Ink.stone)
        box(1.2,1.4,0,6,0.5,2.5,Ink.stone)
        box(1.2,1.4,0,0.5,8,2.5,Ink.stone)
        for i in 0..<8 {
            box(1.2,1.4+Double(i),2.5,0.5,0.46,0.35,Ink.path)
        }
        // Keep, lanterns, stepped roofs and pennant.
        for (x,z,h,w) in [(2.1,2.1,6.5,2.0),(2.3,4.6,8.7,2.6),(2.0,7.5,5.1,1.6)] {
            box(x,z,0,w,w,h,Ink.stone)
            box(x-0.1,z-0.1,h,w+0.2,w+0.2,0.25,Ink.path)
            for i in 0..<3 {
                let inset = Double(i) * w / 7
                box(x+inset,z+inset,h+0.25+Double(i)*0.6,w-2*inset,w-2*inset,0.6,Ink.plum)
            }
            for i in 1...2 {
                box(x+w,z+w*Double(i)/3,h-1.8,0.05,0.22,0.9,Ink.shine.opacity(0.83+0.14*cos(time*4+x)))
            }
        }
        box(3.55,5.8,10.6,0.08,0.08,1.6,Ink.gold)
        for i in 0..<7 {
            let n = Double(i)
            box(3.6+n*0.18,5.8,11.6+sin(time*3-n*0.6)*0.08,0.19,0.06,0.6,Ink.sunset)
        }
        // Mount banners in rows on the main wall.
        let flags = snapshot.people.enumerated().flatMap { index, person in
            Array(repeating: Ink.zones[index % 2], count: person.flagCount)
        }
        for (i,color) in flags.prefix(32).enumerated() {
            let z = 4.65 + Double(i % 8)*0.31
            let h = 5.6 - Double(i / 8)*1.2
            box(4.91,z,h,0.06,0.26,0.94,color)
            box(4.97,z,h+0.91,0.05,0.29,0.08,Ink.gold)
        }
        for item in Structure.allCases {
            let planned = !snapshot.built.contains(item.id)
            let scale = building == item ? max(0.04, progress) : 1
            if item == .tower {
                box(7,1.2,0,2,2,6*scale,Ink.stone,planned: planned)
                box(6.8,1,6*scale,2.4,2.4,0.55*scale,Ink.plum,planned: planned)
                for i in 0..<3 {
                    box(7,1+Double(i)*0.95,6.55*scale,0.45,0.48,0.5*scale,Ink.path,planned: planned)
                }
            } else {
                for z in [5.6,8.4] { box(6.8,z,0,1.3,1,3*scale,Ink.stone,planned: planned) }
                box(6.8,5.6,3*scale,1.3,3.8,0.8*scale,Ink.plum,planned: planned)
            }
        }
        // Market stall and vendor.
        box(7.9,4.4,0,1.1,1.8,0.75,Ink.stone)
        box(8,4.4,0,0.12,0.12,2,Ink.gold)
        box(8,6,0,0.12,0.12,2,Ink.gold)
        box(7.5,4.2,2,1.6,2.1,0.18,Ink.plum)
        person(8.2,5.1,0.72 + 0.06*sin(time*2),Ink.gold)
        person(8.35,8.9+1.6*sin(time*0.48),0.1,Ink.plum)
        person(10+1.35*sin(time*0.54),7.4,0.1,Ink.gold)
        for (x,z) in [(5.0,10.5),(9.8,1.2),(10.9,2.9),(10.5,10.4)] {
            let sway = sin(time*1.2+x)*0.07
            box(x,z,0,0.35,0.35,0.8,Ink.panel)
            box(x-0.4+sway,z-0.4,0.6,1.15,1.15,1.3,Ink.jade)
            box(x-0.2+sway*2,z-0.2,1.9,0.75,0.75,1,Ink.jade)
        }
    }

    private func person(_ x: Double, _ z: Double, _ base: Double, _ color: Color) {
        box(x,z,base,0.24,0.24,0.68,color)
        box(x,z,base+0.68,0.24,0.24,0.25,Ink.cream)
    }
}

struct SceneClock<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var phase
    @State private var visible = false
    @ViewBuilder var content: (Double, Date?) -> Content

    var body: some View {
        let animate = visible && phase == .active && !reduce
        TimelineView(.animation(minimumInterval: 1.0/24, paused: !animate)) { tick in
            let seconds = animate ? tick.date.timeIntervalSinceReferenceDate : 0
            content(seconds, animate ? tick.date : nil)
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }
}
