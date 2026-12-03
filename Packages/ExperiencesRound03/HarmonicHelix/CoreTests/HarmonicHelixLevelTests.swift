// HarmonicHelixLevelTests — feature R03-G01-01 T-R03G0101-003 (FR-R03G0101-001 … 003; SC-R03G0101-001, 002;
// clarifications Q1, Q2; research D2). The level ranges, ten fixed levels that round-trip byte for byte with pinned
// fingerprints, the canonical stored form (sorted keys, no whitespace, one LF, harmonics as objects) and every refusal
// with its error case and reason code, in the stated validation order; decode refusals for unreadable, newer-schema,
// wrong-hold, re-checked and non-canonical bytes.
//
// Pinning rule (tasks.md T-R03G0101-003): a pinned value "RECORD" prints the computed fingerprint and records an issue;
// the lead pins the value after two host runs agree. The base spiral is a circle of radius 4,096 grid units (x sine at
// phase 16,384, y sine at phase 0, frequency 1,024, so 64 samples make a full turn), rise 32, 64 samples. Explicit
// types, plain loops, fixed values only.
import Foundation
import Testing
import VisualCoreMath
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixLevelTests {
    typealias Level = HarmonicHelixLevel

    /// The pinned fingerprints of ``fixtures()``, in order (pinned 2026-12-03 from the first host run after two runs
    /// agreed; equal on iOS 27.2 and 26.5).
    static let pinnedFingerprints: [String] = [
        "45e95c8308a4255925b8194e4013d962d8faaada81855a3617ef3abfbf65aa5b",
        "d540a76c2b4f61b1ff1beeb80ac149cc3c27d620fa37057d6a7d59b4782e2e4a",
        "8a73ed8271428da7b99c329e2804d2e7ba295ccc5a2ecb4e7b4fe3c670be1110",
        "ffccadf62d48a9826ef357946b13a512f94d7886675e42e8605b48c20cb96c48",
        "c6bac5649b2e96dc66d703639cc37a1c75badfe387fae06b98854e04fc7b13d9",
        "00ac76aa8fd248b997385b93887b86676e67999cb090ad4660815f2840973665",
        "807d3d9f026d2d54c98c9c165ea496e65f99c921cd8f4f14a25c5597a71ca0a8",
        "938e993bf19014594f4b561ebcc916190f20df6deb06a3002394f94e18064047",
        "f88b60d52ecf1c8143e549859d5658ee985919ebe43483bdf3cc788ddf5ccd98",
        "2c16e1e745e863f475f0a7bb071960235bf3f4173a93072ee70e0d53f6575d33",
    ]

    // MARK: Builders

    /// A circle of `radius` grid units: x = r·sin(θ + quarter turn), y = r·sin θ, 1,024 phase units per sample.
    static func circle(radius: Int32 = 4_096, rise: Int = 32, samples: Int = 64) -> HelixSpiral {
        HelixSpiral(x: [Harmonic(amplitude: radius, frequency: 1_024, phase: 16_384)],
                    y: [Harmonic(amplitude: radius, frequency: 1_024, phase: 0)], rise: rise, samples: samples)
    }

    /// The x-harmonic dial of spiral `spiral` with `steps` and `start`.
    static func dial(_ spiral: Int = 0, axis: HelixAxis = .x, harmonic: Int = 0, steps: Int = 64,
                     start: Int = 0) -> HelixDial {
        HelixDial(spiral: spiral, axis: axis, harmonic: harmonic, steps: steps, start: start)
    }

    /// The three rings of the base circle at samples 8, 24 and 40 (dial step 0), radius `radius`.
    static func circleRings(radius: Int = 64) -> [HelixRing] {
        [HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 2_896, y: 2_896, z: 256), radius: radius),
         HelixRing(spiral: 0, order: 1, centre: GridPoint(x: -2_896, y: 2_896, z: 768), radius: radius),
         HelixRing(spiral: 0, order: 2, centre: GridPoint(x: -2_896, y: -2_896, z: 1_280), radius: radius)]
    }

    /// A sphere volume of `radius` at (x, y, z).
    static func sphere(_ x: Int, _ y: Int, _ z: Int, radius: Int) -> HelixVolume {
        HelixVolume(a: GridPoint(x: x, y: y, z: z), b: GridPoint(x: x, y: y, z: z), radius: radius)
    }

    /// The base level with any part replaced.
    static func base(id: String = "hh-base", spirals: [HelixSpiral] = [circle()], dials: [HelixDial] = [dial()],
                     rings: [HelixRing] = circleRings(), volumes: [HelixVolume] = [], budget: Int = 14,
                     spin: Int = 0, impossible: Bool = false) throws(HarmonicHelixError) -> Level {
        try Level(id: id, spirals: spirals, dials: dials, rings: rings, volumes: volumes, budget: budget, spin: spin,
                  certifiedImpossible: impossible)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(HarmonicHelixError) -> Level) -> HarmonicHelixError? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> HarmonicHelixError? {
        do {
            _ = try Level.decode(Data(text.utf8))
            return nil
        } catch {
            return error
        }
    }

    /// The ten fixed levels.
    static func fixtures() throws -> [Level] {
        var levels: [Level] = []
        // 1: the base circle.
        levels.append(try base(id: "hh-01-circle", dials: [dial(start: 5)]))
        // 2: wide rings and a spin of one sample per tick.
        levels.append(try base(id: "hh-02-spin", rings: circleRings(radius: 150), spin: 1_024))
        // 3: two spirals, the second with two x harmonics and a y dial of 16 steps.
        let second: HelixSpiral = HelixSpiral(
            x: [Harmonic(amplitude: 2_048, frequency: 1_024, phase: 16_384),
                Harmonic(amplitude: 512, frequency: 512, phase: 0)],
            y: [Harmonic(amplitude: 2_048, frequency: 1_024, phase: 0)], rise: 48, samples: 48)
        var twoRings: [HelixRing] = circleRings()
        twoRings.append(HelixRing(spiral: 1, order: 0, centre: GridPoint(x: 1_931, y: 2_038, z: 240), radius: 64))
        twoRings.append(HelixRing(spiral: 1, order: 1, centre: GridPoint(x: -358, y: 0, z: 960), radius: 64))
        twoRings.append(HelixRing(spiral: 1, order: 2, centre: GridPoint(x: -1_453, y: -2_038, z: 1_680), radius: 64))
        levels.append(try base(id: "hh-03-two", spirals: [circle(), second],
                               dials: [dial(), dial(1, axis: .y, steps: 16, start: 7)], rings: twoRings, budget: 18))
        // 4: a sphere and a column capsule.
        let column: HelixVolume = HelixVolume(a: GridPoint(x: 0, y: 0, z: -1_000), b: GridPoint(x: 0, y: 0, z: 3_000),
                                              radius: 500)
        levels.append(try base(id: "hh-04-volumes", volumes: [sphere(-4_007, 799, 960, radius: 32), column]))
        // 5: three spirals, one ring each, three dials.
        var threeRings: [HelixRing] = []
        for s in 0..<3 {
            threeRings.append(HelixRing(spiral: s, order: 0, centre: GridPoint(x: 1_000 * s, y: 0, z: 64), radius: 99))
        }
        levels.append(try base(id: "hh-05-three", spirals: [circle(), circle(radius: 3_000), circle(radius: 2_000)],
                               dials: [dial(0), dial(1, steps: 32), dial(2, axis: .y, steps: 128, start: 127)],
                               rings: threeRings, budget: 22, spin: 7))
        // 6: every count at its upper limit.
        levels.append(try maximal())
        // 7: a negative fixture carrying the impossible certificate.
        levels.append(try base(id: "hh-07-impossible", impossible: true))
        // 8: every value at its lower limit.
        let tiny: HelixSpiral = HelixSpiral(x: [Harmonic(amplitude: -32_768, frequency: 0, phase: 0)],
                                            y: [Harmonic(amplitude: 0, frequency: 0, phase: 65_535)], rise: 1,
                                            samples: 2)
        levels.append(try base(id: "8", spirals: [tiny], dials: [dial(steps: 4, start: 3)],
                               rings: [HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 0, y: 0, z: 0), radius: 1)],
                               budget: 1))
        // 9: coordinates and radii at their extremes.
        let far: GridPoint = GridPoint(x: -1_000_000, y: 1_000_000, z: -1_000_000)
        let farRing: HelixRing = HelixRing(spiral: 0, order: 0, centre: far, radius: 262_144)
        let farVolume: HelixVolume = HelixVolume(a: far, b: GridPoint(x: 1_000_000, y: -1_000_000, z: 1_000_000),
                                                 radius: 262_144)
        levels.append(try base(id: "hh-09-far", rings: [farRing], volumes: [farVolume], budget: 50))
        // 10: rings listed out of order across two spirals.
        let mixed: [HelixRing] = [
            HelixRing(spiral: 1, order: 1, centre: GridPoint(x: 5, y: 6, z: 7), radius: 10),
            HelixRing(spiral: 0, order: 2, centre: GridPoint(x: -5, y: 6, z: 7), radius: 11),
            HelixRing(spiral: 0, order: 0, centre: GridPoint(x: 5, y: -6, z: 7), radius: 12),
            HelixRing(spiral: 1, order: 0, centre: GridPoint(x: 5, y: 6, z: -7), radius: 13),
            HelixRing(spiral: 0, order: 1, centre: GridPoint(x: 0, y: 0, z: 0), radius: 14),
        ]
        levels.append(try base(id: "hh-10-mixed-order", spirals: [circle(), circle(radius: 1_024, rise: 7)],
                               dials: [dial(1, axis: .y)], rings: mixed, budget: 9, spin: 1))
        return levels
    }

    /// A level with 3 spirals of 8 + 8 harmonics, 512 samples of rise 1,953, 8 dials, 12 rings, 16 volumes, budget
    /// 50 and spin 1,024.
    static func maximal() throws(HarmonicHelixError) -> Level {
        var spirals: [HelixSpiral] = []
        for s in 0..<3 {
            var xs: [Harmonic] = []
            var ys: [Harmonic] = []
            for h in 0..<8 {
                let sign: Int32 = h % 2 == 0 ? 1 : -1
                xs.append(Harmonic(amplitude: sign * 32_768, frequency: Int32(h * 128 + s), phase: Int32(h * 8_191)))
                ys.append(Harmonic(amplitude: -sign * 4_096 * Int32(h + 1), frequency: 1_024, phase: 65_535))
            }
            spirals.append(HelixSpiral(x: xs, y: ys, rise: 1_953, samples: 512))
        }
        var dials: [HelixDial] = []
        let stepCounts: [Int] = [4, 8, 16, 32, 64, 128, 256, 1_024]
        for d in 0..<8 {
            dials.append(dial(d % 3, axis: d % 2 == 0 ? .x : .y, harmonic: 7 - d % 8, steps: stepCounts[d],
                              start: stepCounts[d] - 1))
        }
        var rings: [HelixRing] = []
        for r in 0..<12 {
            rings.append(HelixRing(spiral: r % 3, order: r / 3,
                                   centre: GridPoint(x: r * 1_000, y: -r * 999, z: r * 80_000), radius: 1 + r * 1_000))
        }
        var volumes: [HelixVolume] = []
        for v in 0..<16 {
            volumes.append(HelixVolume(a: GridPoint(x: v, y: -v, z: v * 60_000),
                                       b: GridPoint(x: v * 3, y: v * 5, z: v * 60_000 + 7), radius: 262_144 - v))
        }
        return try Level(id: "hh-06-maximal-0123456789", spirals: spirals, dials: dials, rings: rings,
                         volumes: volumes, budget: 50, spin: 1_024)
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schema == 1)
        #expect(Level.gridPerUnit == 1_024)
        #expect(Level.hold == 6)
        #expect(Level.maxIDLength == 64)
        #expect(Level.spiralCounts == 1...3)
        #expect(Level.rises == 1...1_953)
        #expect(Level.sampleCounts == 2...512)
        #expect(Level.dialCounts == 1...8)
        #expect(Level.dialSteps == 4...1_024)
        #expect(Level.ringCounts == 1...12)
        #expect(Level.volumeCounts == 0...16)
        #expect(Level.radii == 1...262_144)
        #expect(Level.coordinateRange == -1_000_000...1_000_000)
        #expect(Level.budgets == 1...50)
        #expect(Level.spins == 0...1_024)
        #expect(511 * Level.rises.upperBound < 1_000_000, "z stays inside Segment3's range")
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try Self.fixtures()
        #expect(levels.count == 10)
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let bytes: Data = level.encoded()
            #expect(bytes.last == 0x0A, "\(level.id) ends with LF")
            var lineFeeds: Int = 0
            for byte in bytes {
                #expect(byte != 0x0D, "\(level.id) has no CR")
                #expect(byte != 0x20, "\(level.id) has no spaces")
                if byte == 0x0A { lineFeeds += 1 }
            }
            #expect(lineFeeds == 1, "\(level.id) has exactly one LF")
            let decoded: Level = try Level.decode(bytes)
            #expect(decoded == level, "\(level.id) decodes to itself")
            #expect(decoded.encoded() == bytes, "\(level.id) re-encodes byte for byte")
            #expect(decoded.fingerprint == level.fingerprint)
            #expect(level.fingerprint == StableHash.sha256Hex(Array(bytes)))
            #expect(level.fingerprint.count == 64)
            seen.insert(level.fingerprint)
            let pinned: String = Self.pinnedFingerprints[index]
            if pinned == "RECORD" {
                print("HarmonicHelixLevelTests pin \(index) \(level.id): \(level.fingerprint)")
                Issue.record("fingerprint of \(level.id) not pinned yet: \(level.fingerprint)")
            } else {
                #expect(level.fingerprint == pinned, "pinned fingerprint of \(level.id)")
            }
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try Self.base(id: "hh-form", dials: [Self.dial(start: 5)],
                                         volumes: [Self.sphere(1, 2, 3, radius: 4)])
        let text: String = String(decoding: level.encoded(), as: UTF8.self)
        let expected: String = "{\"budget\":14,\"certifiedImpossible\":false,"
            + "\"dials\":[{\"axis\":\"x\",\"harmonic\":0,\"spiral\":0,\"start\":5,\"steps\":64}],"
            + "\"hold\":6,\"id\":\"hh-form\","
            + "\"rings\":[{\"centre\":{\"x\":2896,\"y\":2896,\"z\":256},\"order\":0,\"radius\":64,\"spiral\":0},"
            + "{\"centre\":{\"x\":-2896,\"y\":2896,\"z\":768},\"order\":1,\"radius\":64,\"spiral\":0},"
            + "{\"centre\":{\"x\":-2896,\"y\":-2896,\"z\":1280},\"order\":2,\"radius\":64,\"spiral\":0}],"
            + "\"schema\":1,\"spin\":0,"
            + "\"spirals\":[{\"rise\":32,\"samples\":64,"
            + "\"x\":[{\"amplitude\":4096,\"frequency\":1024,\"phase\":16384}],"
            + "\"y\":[{\"amplitude\":4096,\"frequency\":1024,\"phase\":0}]}],"
            + "\"volumes\":[{\"a\":{\"x\":1,\"y\":2,\"z\":3},\"b\":{\"x\":1,\"y\":2,\"z\":3},\"radius\":4}]}\n"
        #expect(text == expected)
    }

    // MARK: Refusals

    /// One refusal case: a label, the expected error and the build that must throw it.
    struct Refusal {
        let label: String
        let expected: HarmonicHelixError
        let code: String
        let build: () throws(HarmonicHelixError) -> Level
    }

    static func refusals() -> [Refusal] {
        typealias E = HarmonicHelixError
        var cases: [Refusal] = []
        let one: HelixSpiral = circle()
        cases.append(Refusal(label: "empty id", expected: E.id(""), code: "r3-g01.id",
                             build: { () throws(E) -> Level in try base(id: "") }))
        cases.append(Refusal(label: "id not a slug", expected: E.id("HH_01"), code: "r3-g01.id",
                             build: { () throws(E) -> Level in try base(id: "HH_01") }))
        let long: String = String(repeating: "a", count: 65)
        cases.append(Refusal(label: "id of 65", expected: E.id(long), code: "r3-g01.id",
                             build: { () throws(E) -> Level in try base(id: long) }))
        cases.append(Refusal(label: "0 spirals", expected: E.spiral(index: 0, reason: "count"), code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: []) }))
        cases.append(Refusal(label: "4 spirals", expected: E.spiral(index: 4, reason: "count"), code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: [one, one, one, one]) }))
        cases.append(Refusal(label: "rise 0", expected: E.spiral(index: 1, reason: "rise"), code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: [one, circle(rise: 0)]) }))
        cases.append(Refusal(label: "rise 1954", expected: E.spiral(index: 0, reason: "rise"), code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: [circle(rise: 1_954)]) }))
        cases.append(Refusal(label: "samples 1", expected: E.spiral(index: 0, reason: "samples"),
                             code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: [circle(samples: 1)]) }))
        cases.append(Refusal(label: "samples 513", expected: E.spiral(index: 0, reason: "samples"),
                             code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: [circle(samples: 513)]) }))
        var nine: [Harmonic] = []
        for _ in 0..<9 { nine.append(Harmonic(amplitude: 1, frequency: 1, phase: 1)) }
        let nineX: HelixSpiral = HelixSpiral(x: nine, y: one.y, rise: 32, samples: 64)
        cases.append(Refusal(label: "9 harmonics", expected: E.harmonic(spiral: 0, reason: "x.count"),
                             code: "r3-g01.harmonic",
                             build: { () throws(E) -> Level in try base(spirals: [nineX]) }))
        let noY: HelixSpiral = HelixSpiral(x: one.x, y: [], rise: 32, samples: 64)
        cases.append(Refusal(label: "0 y harmonics", expected: E.harmonic(spiral: 0, reason: "y.count"),
                             code: "r3-g01.harmonic",
                             build: { () throws(E) -> Level in try base(spirals: [noY]) }))
        let loud: HelixSpiral = HelixSpiral(
            x: [one.x[0], Harmonic(amplitude: 32_769, frequency: 0, phase: 0)], y: one.y, rise: 32, samples: 64)
        cases.append(Refusal(label: "amplitude 32769", expected: E.harmonic(spiral: 0, reason: "x.1.amplitude"),
                             code: "r3-g01.harmonic",
                             build: { () throws(E) -> Level in try base(spirals: [loud]) }))
        let fast: HelixSpiral = HelixSpiral(x: one.x, y: [Harmonic(amplitude: 1, frequency: 1_025, phase: 0)],
                                            rise: 32, samples: 64)
        cases.append(Refusal(label: "frequency 1025", expected: E.harmonic(spiral: 0, reason: "y.0.frequency"),
                             code: "r3-g01.harmonic",
                             build: { () throws(E) -> Level in try base(spirals: [fast]) }))
        let turned: HelixSpiral = HelixSpiral(x: one.x, y: [Harmonic(amplitude: 1, frequency: 1, phase: 65_536)],
                                              rise: 32, samples: 64)
        cases.append(Refusal(label: "phase 65536", expected: E.harmonic(spiral: 0, reason: "y.0.phase"),
                             code: "r3-g01.harmonic",
                             build: { () throws(E) -> Level in try base(spirals: [turned]) }))
        cases.append(Refusal(label: "0 dials", expected: E.dial(index: 0, reason: "count"), code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: []) }))
        var nineDials: [HelixDial] = []
        for _ in 0..<9 { nineDials.append(dial()) }
        cases.append(Refusal(label: "9 dials", expected: E.dial(index: 9, reason: "count"), code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: nineDials) }))
        cases.append(Refusal(label: "dial on a missing spiral", expected: E.dial(index: 1, reason: "spiral"),
                             code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: [dial(), dial(1)]) }))
        cases.append(Refusal(label: "dial on a missing harmonic", expected: E.dial(index: 0, reason: "harmonic"),
                             code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: [dial(axis: .y, harmonic: 1)]) }))
        cases.append(Refusal(label: "steps 3", expected: E.dial(index: 0, reason: "steps"), code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: [dial(steps: 3)]) }))
        cases.append(Refusal(label: "steps 12", expected: E.dial(index: 0, reason: "steps"), code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: [dial(steps: 12)]) }))
        cases.append(Refusal(label: "steps 2048", expected: E.dial(index: 0, reason: "steps"), code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: [dial(steps: 2_048)]) }))
        cases.append(Refusal(label: "start equal to steps", expected: E.dial(index: 0, reason: "start"),
                             code: "r3-g01.dial",
                             build: { () throws(E) -> Level in try base(dials: [dial(steps: 64, start: 64)]) }))
        cases.append(Refusal(label: "0 rings", expected: E.ring(index: 0, reason: "count"), code: "r3-g01.ring",
                             build: { () throws(E) -> Level in try base(rings: []) }))
        var thirteen: [HelixRing] = []
        for r in 0..<13 {
            thirteen.append(HelixRing(spiral: 0, order: r, centre: GridPoint(x: 0, y: 0, z: r), radius: 5))
        }
        cases.append(Refusal(label: "13 rings", expected: E.ring(index: 13, reason: "count"), code: "r3-g01.ring",
                             build: { () throws(E) -> Level in try base(rings: thirteen) }))
        let origin: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        cases.append(Refusal(label: "ring on a missing spiral", expected: E.ring(index: 0, reason: "spiral"),
                             code: "r3-g01.ring",
                             build: { () throws(E) -> Level in
                                 try base(rings: [HelixRing(spiral: 1, order: 0, centre: origin, radius: 5)])
                             }))
        let gap: [HelixRing] = [HelixRing(spiral: 0, order: 0, centre: origin, radius: 5),
                                HelixRing(spiral: 0, order: 2, centre: origin, radius: 5)]
        cases.append(Refusal(label: "ring order gap", expected: E.ring(index: 1, reason: "order-gap"),
                             code: "r3-g01.ring", build: { () throws(E) -> Level in try base(rings: gap) }))
        let duplicate: [HelixRing] = [HelixRing(spiral: 0, order: 0, centre: origin, radius: 5),
                                      HelixRing(spiral: 0, order: 1, centre: origin, radius: 5),
                                      HelixRing(spiral: 0, order: 1, centre: origin, radius: 6)]
        cases.append(Refusal(label: "duplicate ring order", expected: E.ring(index: 2, reason: "duplicate-order"),
                             code: "r3-g01.ring", build: { () throws(E) -> Level in try base(rings: duplicate) }))
        cases.append(Refusal(label: "ring radius 0", expected: E.ring(index: 0, reason: "radius"), code: "r3-g01.ring",
                             build: { () throws(E) -> Level in
                                 try base(rings: [HelixRing(spiral: 0, order: 0, centre: origin, radius: 0)])
                             }))
        let beyond: GridPoint = GridPoint(x: 0, y: 1_000_001, z: 0)
        cases.append(Refusal(label: "ring centre beyond 1,000,000", expected: E.ring(index: 0, reason: "centre"),
                             code: "r3-g01.ring",
                             build: { () throws(E) -> Level in
                                 try base(rings: [HelixRing(spiral: 0, order: 0, centre: beyond, radius: 5)])
                             }))
        cases.append(Refusal(label: "volume radius 262145", expected: E.volume(index: 0, reason: "radius"),
                             code: "r3-g01.volume",
                             build: { () throws(E) -> Level in try base(volumes: [sphere(0, 0, 0, radius: 262_145)]) }))
        cases.append(Refusal(label: "volume end b beyond", expected: E.volume(index: 1, reason: "b"),
                             code: "r3-g01.volume",
                             build: { () throws(E) -> Level in
                                 try base(volumes: [sphere(0, 0, 0, radius: 5),
                                                    HelixVolume(a: origin, b: beyond, radius: 5)])
                             }))
        var seventeen: [HelixVolume] = []
        for v in 0..<17 { seventeen.append(sphere(v, 0, 0, radius: 1)) }
        cases.append(Refusal(label: "17 volumes", expected: E.volume(index: 17, reason: "count"),
                             code: "r3-g01.volume",
                             build: { () throws(E) -> Level in try base(volumes: seventeen) }))
        cases.append(Refusal(label: "budget 0", expected: E.budget(0), code: "r3-g01.budget",
                             build: { () throws(E) -> Level in try base(budget: 0) }))
        cases.append(Refusal(label: "budget 51", expected: E.budget(51), code: "r3-g01.budget",
                             build: { () throws(E) -> Level in try base(budget: 51) }))
        cases.append(Refusal(label: "spin 1025", expected: E.spin(1_025), code: "r3-g01.spin",
                             build: { () throws(E) -> Level in try base(spin: 1_025) }))
        cases.append(Refusal(label: "spin -1", expected: E.spin(-1), code: "r3-g01.spin",
                             build: { () throws(E) -> Level in try base(spin: -1) }))
        cases.append(Refusal(label: "id before budget", expected: E.id(""), code: "r3-g01.id",
                             build: { () throws(E) -> Level in try base(id: "", budget: 0, spin: 2_000) }))
        cases.append(Refusal(label: "spirals before dials", expected: E.spiral(index: 0, reason: "rise"),
                             code: "r3-g01.spiral",
                             build: { () throws(E) -> Level in try base(spirals: [circle(rise: 0)], dials: []) }))
        cases.append(Refusal(label: "rings before volumes", expected: E.ring(index: 0, reason: "count"),
                             code: "r3-g01.ring",
                             build: { () throws(E) -> Level in
                                 try base(rings: [], volumes: [sphere(0, 0, 0, radius: 0)])
                             }))
        return cases
    }

    @Test func everyRefusalNamesItsField() {
        let cases: [Refusal] = Self.refusals()
        #expect(cases.count >= 12)
        for refusalCase in cases {
            let error: HarmonicHelixError? = Self.refusal(refusalCase.build)
            #expect(error == refusalCase.expected, "\(refusalCase.label)")
            #expect(error?.reasonCode == refusalCase.code, "\(refusalCase.label) reason code")
        }
    }

    @Test func reasonCodesAreStable() {
        typealias E = HarmonicHelixError
        let errors: [E] = [.schema(2), .id("x"), .spiral(index: 0, reason: "rise"), .harmonic(spiral: 0, reason: "x"),
                           .dial(index: 0, reason: "steps"), .ring(index: 0, reason: "radius"),
                           .volume(index: 0, reason: "a"), .budget(0), .spin(0), .encoding("hold")]
        let codes: [String] = ["r3-g01.schema", "r3-g01.id", "r3-g01.spiral", "r3-g01.harmonic", "r3-g01.dial",
                               "r3-g01.ring", "r3-g01.volume", "r3-g01.budget", "r3-g01.spin", "r3-g01.encoding"]
        for index in 0..<errors.count {
            #expect(errors[index].reasonCode == codes[index])
        }
    }

    @Test func decodeRefusesBadBytes() throws {
        let level: Level = try Self.base(id: "hh-decode")
        let text: String = String(decoding: level.encoded(), as: UTF8.self)
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        #expect(Self.decodeRefusal("not json") == .encoding("unreadable"))
        #expect(Self.decodeRefusal("") == .encoding("unreadable"))
        let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        #expect(Self.decodeRefusal(newer) == .schema(2))
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g01.schema")
        let older: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":0")
        #expect(Self.decodeRefusal(older) == .schema(0))
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":14,", with: "")
        #expect(Self.decodeRefusal(noBudget) == .encoding("unreadable"))
        let hold: String = text.replacingOccurrences(of: "\"hold\":6", with: "\"hold\":7")
        #expect(Self.decodeRefusal(hold) == .encoding("hold"))
        let broke: String = text.replacingOccurrences(of: "\"budget\":14", with: "\"budget\":51")
        #expect(Self.decodeRefusal(broke) == .budget(51), "decoding re-checks the rules")
        let wide: String = text.replacingOccurrences(of: "\"radius\":64", with: "\"radius\":0")
        #expect(Self.decodeRefusal(wide) == .ring(index: 0, reason: "radius"))
        let spaced: String = text.replacingOccurrences(of: "\"budget\":14", with: "\"budget\": 14")
        #expect(Self.decodeRefusal(spaced) == .encoding("noncanonical"))
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed) == .encoding("noncanonical"))
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf) == .encoding("noncanonical"))
        let hugeAmplitude: String = text.replacingOccurrences(of: "\"amplitude\":4096,\"frequency\":1024,\"phase\":0",
                                                              with: "\"amplitude\":4294967296,\"frequency\":1024,"
                                                                  + "\"phase\":0")
        #expect(Self.decodeRefusal(hugeAmplitude) == .encoding("unreadable"), "a value beyond Int32")
        let badAxis: String = text.replacingOccurrences(of: "\"axis\":\"x\"", with: "\"axis\":\"z\"")
        #expect(Self.decodeRefusal(badAxis) == .encoding("unreadable"))
    }

    @Test func aFailureNeverChangesALevel() throws {
        let level: Level = try Self.base(id: "hh-stable")
        let before: String = level.fingerprint
        let bytes: Data = level.encoded()
        _ = Self.refusal { () throws(HarmonicHelixError) -> Level in try Self.base(id: "hh-stable", budget: 0) }
        _ = Self.decodeRefusal("not json")
        #expect(level.fingerprint == before)
        #expect(level.encoded() == bytes)
    }
}
