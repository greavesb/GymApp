import Foundation

/// Garmin FIT profile 21.223. Local message definitions are little endian.
struct WorkoutFile {
    let name: String
    let bytes: Data

    private static let movement: [String: (UInt16, UInt16)] = [
        "db-bench":(0,6), "bench":(0,1), "floor-press":(0,7), "rdl":(8,23),
        "kb-deadlift":(8,20), "bridge":(10,11), "hip-thrust":(10,1), "dead-bug":(11,1),
        "seated-curl":(15,0), "lying-curl":(15,0), "lunge":(17,82), "pull-up":(21,38),
        "pulldown":(21,13), "low-row":(23,18), "db-row":(23,40), "db-overhead":(24,15),
        "barbell-overhead":(24,14), "machine-overhead":(24,.max), "squat":(28,6),
        "goblet":(28,37), "split-squat":(28,28), "step-up":(28,32), "dip":(30,2), "pushdown":(30,39)
    ]

    static func crc(_ data: Data) -> UInt16 {
        var result: UInt16 = 0
        for byte in data {
            result ^= UInt16(byte)
            for _ in 0..<8 {
                result = (result >> 1) ^ (result & 1 == 0 ? 0 : 0xA001)
            }
        }
        return result
    }

    init?(_ workout: Workout) {
        let zone = workout.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current
        func timestamp(_ date: Date) -> UInt32? {
            UInt32(exactly: (date.timeIntervalSince1970 - 631065600).rounded(.down))
        }
        guard let end = workout.finished, end >= workout.started, workout.logged > 0,
              let start = timestamp(workout.started), let finish = timestamp(end),
              let local = UInt32(exactly: Int(finish) + zone.secondsFromGMT(for: end)),
              let ms = UInt32(exactly: (workout.duration * 1000).rounded()), ms < .max else { return nil }
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = zone
        format.dateFormat = "yyyy-MM-dd"
        name = "weight-training-" + format.string(from: workout.started) + ".fit"

        var body = Data()
        let u16: UInt8 = 0x84, u32: UInt8 = 0x86, u8: UInt8 = 2, enumeration: UInt8 = 0
        func define(_ id: UInt8, _ message: UInt16, _ fields: [(UInt8, UInt8)]) {
            body.append(contentsOf: [0x40 | id, 0, 0])
            body.little(message)
            body.append(UInt8(fields.count))
            for (number, type) in fields {
                body.append(contentsOf: [number, type == u32 ? 4 : type == u16 ? 2 : 1, type])
            }
        }
        define(0, 0, [(0,enumeration),(1,u16),(2,u16),(4,u32)])
        body.append(contentsOf: [0,4])
        body.little(UInt16(255))
        body.little(UInt16(1))
        body.little(start)

        // Only the session bounds are known. Do not synthesize heart rate or calories.
        define(1, 20, [(253,u32)])
        body.append(1)
        body.little(start)
        define(2, 225, [(254,u32),(5,u8),(3,u16),(4,u16),(9,u16),(7,u16),(8,u16),(10,u16)])
        var index: UInt16 = 0
        for slot in workout.slots {
            let category = Self.movement[slot.exercise.id] ?? (.max, .max)
            for record in slot.sets {
                guard index < .max, let reps = UInt16(exactly: record.reps), reps < .max,
                      let weight = UInt16(exactly: (record.pounds / 2.2046226218 * 16).rounded()),
                      weight < .max else { return nil }
                body.append(2)
                body.little(start + min(UInt32(index), finish - start))
                body.append(1)
                body.little(reps)
                body.little(weight == 0 ? UInt16.max : weight)
                body.little(UInt16(2))
                body.little(category.0)
                body.little(category.1)
                body.little(index)
                index += 1
            }
        }
        body.append(1)
        body.little(finish)
        define(3, 19, [(253,u32),(2,u32),(7,u32),(8,u32),(254,u16)])
        body.append(3)
        for value in [finish,start,ms,ms] { body.little(value) }
        body.little(UInt16(0))
        define(4, 18, [(253,u32),(2,u32),(5,enumeration),(6,enumeration),(7,u32),(8,u32),(25,u16),(26,u16)])
        body.append(4)
        body.little(finish)
        body.little(start)
        body.append(contentsOf: [10,20])
        body.little(ms)
        body.little(ms)
        body.little(UInt16(0))
        body.little(UInt16(1))
        define(5, 34, [(253,u32),(5,u32),(1,u16),(0,u32),(2,enumeration)])
        body.append(5)
        body.little(finish)
        body.little(local)
        body.little(UInt16(1))
        body.little(ms)
        body.append(0)

        var file = Data([14, 0x20])
        file.little(UInt16(21223))
        file.little(UInt32(body.count))
        file.append(contentsOf: ".FIT".utf8)
        file.little(Self.crc(file))
        file.append(body)
        file.little(Self.crc(file))
        bytes = file
    }
}

private extension Data {
    mutating func little<T: FixedWidthInteger>(_ value: T) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }
}
