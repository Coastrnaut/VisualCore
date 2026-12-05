// GradientLocksmithProbeTests — feature R03-G06-03 (planning probe of spec clarification 2; research D6). Draws rough
// candidate locks per band shape (aperiodic paintings, a hidden target with distinct hues at every seam place, pins
// at target seam places with the target's δ, a start turned back from the target), repairs extra openings with a pin
// the first competing setting breaks (second-pass clarification 2), solves them with the R03-G06-02 solver and prints
// the work, the certificate size, the opening count and the turns, so the band shapes can be narrowed before the
// compiler is built. It asserts only that every drawn lock is decided or reported; the figures are read from the log.

import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithProbeTests {
    struct Shape {
        let name: String
        let sectors: ClosedRange<Int>
        let wheels: Int
        let free: ClosedRange<Int>
        let geared: ClosedRange<Int>
        let chain: Int
        let fixedRings: ClosedRange<Int>
        let pins: ClosedRange<Int>
        let moves: ClosedRange<Int>
    }

    /// The band shapes of spec clarification 2 (the "Band shapes" table).
    static let shapes: [Shape] = [
        Shape(name: "b1", sectors: 4...6, wheels: 2, free: 1...1, geared: 0...0, chain: 0, fixedRings: 0...0,
              pins: 1...2, moves: 1...3),
        Shape(name: "b2", sectors: 5...7, wheels: 3, free: 2...2, geared: 0...0, chain: 0, fixedRings: 0...0,
              pins: 2...4, moves: 2...5),
        Shape(name: "b3", sectors: 6...8, wheels: 4, free: 2...2, geared: 1...1, chain: 1, fixedRings: 0...0,
              pins: 3...6, moves: 3...7),
        Shape(name: "b4", sectors: 7...10, wheels: 5, free: 2...3, geared: 1...2, chain: 2, fixedRings: 0...1,
              pins: 4...8, moves: 4...9),
        Shape(name: "b5", sectors: 9...12, wheels: 6, free: 3...4, geared: 1...2, chain: 3, fixedRings: 0...1,
              pins: 5...10, moves: 5...12),
    ]

    /// An aperiodic painting of `sectors` hues with neighbouring sectors (cyclically) different.
    static func painting(_ sectors: Int, _ random: inout SeededRandom) -> [Int] {
        while true {
            var hues: [Int] = []
            for index in 0..<sectors {
                var hue: Int = random.int(0...11)
                while index > 0 && hue == hues[index - 1] { hue = random.int(0...11) }
                hues.append(hue)
            }
            if hues[sectors - 1] == hues[0] { continue }
            var periodic: Bool = false
            for turn in 1..<sectors {
                var same: Bool = true
                for index in 0..<sectors where hues[index] != hues[(index + turn) % sectors] {
                    same = false
                    break
                }
                if same { periodic = true }
            }
            if !periodic { return hues }
        }
    }

    struct Draft {
        var sectors: Int
        var kinds: [WheelKind]
        var drivers: [Int?]
        var signs: [Int?]
        var paintings: [[Int]]
        var target: [Int]
        var pins: [LockPin]
        var starts: [Int]
    }

    /// The hue wheel `wheel` shows at `spoke` under `offsets`.
    static func hue(_ draft: Draft, _ offsets: [Int], _ wheel: Int, _ spoke: Int) -> Int {
        let s: Int = draft.sectors
        let sector: Int = ((spoke - offsets[wheel]) % s + s) % s
        return draft.paintings[wheel][sector]
    }

    /// The kinds, drivers and signs of one draw, or nil when the chain limit is broken.
    static func kinds(_ shape: Shape, _ random: inout SeededRandom)
        -> (kinds: [WheelKind], drivers: [Int?], signs: [Int?])? {
        let free: Int = random.int(shape.free)
        let geared: Int = random.int(shape.geared)
        let fixed: Int = shape.wheels - 1 - free - geared
        guard fixed >= shape.fixedRings.lowerBound, fixed <= shape.fixedRings.upperBound else { return nil }
        var pool: [WheelKind] = Array(repeating: .free, count: free) + Array(repeating: .geared, count: geared)
            + Array(repeating: .fixed, count: fixed)
        for index in stride(from: pool.count - 1, to: 0, by: -1) { pool.swapAt(index, random.int(0...index)) }
        let kinds: [WheelKind] = [.fixed] + pool
        var drivers: [Int?] = Array(repeating: nil, count: kinds.count)
        var signs: [Int?] = Array(repeating: nil, count: kinds.count)
        var depth: [Int] = Array(repeating: 0, count: kinds.count)
        for wheel in 1..<kinds.count where kinds[wheel] == .geared {
            var options: [Int] = []
            for driver in 1..<wheel where kinds[driver] != .fixed && depth[driver] < shape.chain {
                options.append(driver)
            }
            guard !options.isEmpty else { return nil }
            let driver: Int = options[random.int(0...(options.count - 1))]
            drivers[wheel] = driver
            signs[wheel] = random.int(0...1) == 0 ? 1 : -1
            depth[wheel] = depth[driver] + 1
        }
        return (kinds, drivers, signs)
    }

    /// One rough draft, or nil when the draw fails a rule.
    static func draw(_ shape: Shape, _ random: inout SeededRandom) -> Draft? {
        let sectors: Int = random.int(shape.sectors)
        guard let drawn = kinds(shape, &random) else { return nil }
        var paintings: [[Int]] = []
        for _ in 0..<shape.wheels { paintings.append(painting(sectors, &random)) }
        var target: [Int] = []
        for wheel in 0..<shape.wheels {
            target.append(drawn.kinds[wheel] == .fixed ? 0 : random.int(0...(sectors - 1)))
        }
        var draft = Draft(sectors: sectors, kinds: drawn.kinds, drivers: drawn.drivers, signs: drawn.signs,
                          paintings: paintings, target: target, pins: [], starts: [])
        var places: [(Int, Int)] = []
        for seam in 0..<(shape.wheels - 1) {
            for spoke in 0..<sectors {
                if hue(draft, target, seam, spoke) == hue(draft, target, seam + 1, spoke) { return nil }
                if !(drawn.kinds[seam] == .fixed && drawn.kinds[seam + 1] == .fixed) { places.append((seam, spoke)) }
            }
        }
        let count: Int = min(random.int(shape.pins), places.count)
        for index in stride(from: places.count - 1, to: 0, by: -1) { places.swapAt(index, random.int(0...index)) }
        var pins: [LockPin] = []
        for (seam, spoke) in places.prefix(count) {
            let delta: Int = ((hue(draft, target, seam + 1, spoke) - hue(draft, target, seam, spoke)) % 12 + 12) % 12
            pins.append(LockPin(seam: seam, spoke: spoke, delta: delta))
        }
        draft.pins = pins.sorted { ($0.seam, $0.spoke) < ($1.seam, $1.spoke) }
        var displacement: [Int] = Array(repeating: 0, count: shape.wheels)
        var total: Int = 0
        for wheel in 0..<shape.wheels where drawn.kinds[wheel] == .free {
            let half: Int = sectors / 2
            let turn: Int = random.int(-half...half)
            displacement[wheel] = -turn
            total += abs(turn)
        }
        guard shape.moves.contains(total) else { return nil }
        for wheel in 0..<shape.wheels where drawn.kinds[wheel] == .geared {
            displacement[wheel] = (drawn.signs[wheel] ?? 1) * displacement[drawn.drivers[wheel] ?? 0]
        }
        var starts: [Int] = []
        for wheel in 0..<shape.wheels {
            starts.append(((target[wheel] + displacement[wheel]) % sectors + sectors) % sectors)
        }
        draft.starts = starts
        return draft
    }

    static func level(_ draft: Draft) -> GradientLocksmithLevel? {
        var wheels: [LockWheel] = []
        for index in 0..<draft.kinds.count {
            var hues: [HueStep] = []
            for hue in draft.paintings[index] { hues.append(HueStep(wrapping: hue)) }
            wheels.append(LockWheel(hues: hues, kind: draft.kinds[index], driver: draft.drivers[index],
                                    sign: draft.signs[index], start: draft.starts[index]))
        }
        return try? GradientLocksmithLevel(id: "gl-probe", sectors: draft.sectors, wheels: wheels, pins: draft.pins,
                                           budget: 60)
    }

    struct Tally {
        var drafts = 0
        var invalid = 0
        var unique = 0
        var ambiguous = 0
        var uncertified = 0
        var undecided = 0
        var outOfBand = 0
        var repairs = 0
        var maxWork = 0
        var maxEntries = 0
        var works: [Int] = []
        var turns: [Int] = []
    }

    /// Solves `draft`, repairing up to the pin maximum; updates `tally`.
    static func evaluate(_ shape: Shape, _ start: Draft, _ tally: inout Tally) {
        var draft: Draft = start
        while true {
            guard let level = level(draft) else { tally.invalid += 1; return }
            let result: LockSolverResult
            do { result = try GradientLocksmithSolver.solve(level) } catch { tally.invalid += 1; return }
            guard case let .solved(witness) = result else {
                if case .undecided = result { tally.undecided += 1 } else { tally.invalid += 1 }
                return
            }
            tally.maxWork = max(tally.maxWork, witness.work)
            guard let certificate = witness.certificate else { tally.uncertified += 1; return }
            tally.maxEntries = max(tally.maxEntries, certificate.entries.count)
            if witness.openingSettings == 1 {
                tally.works.append(witness.work)
                tally.turns.append(witness.turnCount)
                if shape.moves.contains(witness.turnCount) { tally.unique += 1 } else { tally.outOfBand += 1 }
                return
            }
            var targetFree: [Int] = []
            for wheel in level.freeWheels { targetFree.append(draft.target[wheel]) }
            guard let competitor = certificate.solutions.first(where: { $0 != targetFree }),
                  draft.pins.count < shape.pins.upperBound else { tally.ambiguous += 1; return }
            let offsets: [Int] = GradientLocksmithLock.prefixOffsets(level, free: competitor).offsets.wheels
            var added: LockPin? = nil
            search: for seam in 0..<(draft.kinds.count - 1) {
                if draft.kinds[seam] == .fixed && draft.kinds[seam + 1] == .fixed { continue }
                for spoke in 0..<draft.sectors
                where !draft.pins.contains(where: { $0.seam == seam && $0.spoke == spoke }) {
                    let want: Int = ((hue(draft, draft.target, seam + 1, spoke) - hue(draft, draft.target, seam, spoke))
                                     % 12 + 12) % 12
                    let got: Int = ((hue(draft, offsets, seam + 1, spoke) - hue(draft, offsets, seam, spoke))
                                    % 12 + 12) % 12
                    if want != got {
                        added = LockPin(seam: seam, spoke: spoke, delta: want)
                        break search
                    }
                }
            }
            guard let pin = added else { tally.ambiguous += 1; return }
            draft.pins = (draft.pins + [pin]).sorted { ($0.seam, $0.spoke) < ($1.seam, $1.spoke) }
            tally.repairs += 1
        }
    }

    @Test(arguments: [0, 1, 2, 3, 4])
    func probeBand(_ band: Int) {
        let shape: Shape = Self.shapes[band]
        var random = SeededRandom(seed: 0x6C6F_636B_7072_6F62 &+ UInt64(band))
        var tally = Tally()
        var attempts: Int = 0
        while tally.drafts < 60 && attempts < 20_000 {
            attempts += 1
            guard let draft = Self.draw(shape, &random) else { continue }
            tally.drafts += 1
            Self.evaluate(shape, draft, &tally)
        }
        let works: [Int] = tally.works.sorted()
        let median: Int = works.isEmpty ? 0 : works[works.count / 2]
        var histogram: [Int: Int] = [:]
        for turn in tally.turns { histogram[turn, default: 0] += 1 }
        let turnText: String = histogram.keys.sorted().map { "\($0):\(histogram[$0] ?? 0)" }.joined(separator: " ")
        print("PROBE \(shape.name) attempts=\(attempts) drafts=\(tally.drafts) unique=\(tally.unique) "
              + "outOfBand=\(tally.outOfBand) ambiguous=\(tally.ambiguous) uncertified=\(tally.uncertified) "
              + "undecided=\(tally.undecided) invalid=\(tally.invalid) repairs=\(tally.repairs) "
              + "medianWork=\(median) maxWork=\(tally.maxWork) maxEntries=\(tally.maxEntries) turns=[\(turnText)]")
        #expect(tally.drafts > 0)
    }
}
