// BesselFountainProbeTests — feature R03-G07-03 (planning probe of spec clarification 2; research D6). Draws rough
// candidate basins per band shape (slot kinds and modes, a hidden target with Σ |level| within the pump, crowns at
// target heights with the band's half-widths, lids above the target, a start moved from the target), repairs extra
// raising settings with a crown the first competing setting misses (spec clarifications 2 and second pass 1), solves
// them with the R03-G07-02 solver and prints the work, the certificate size, the raising count and the steps, so the
// band shapes can be narrowed before the compiler is built. It asserts only that every band drew candidates; the
// figures are read from the log.

import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainProbeTests {
    struct Shape {
        let name: String
        let rings: [Int]
        let slots: ClosedRange<Int>
        let adjustable: ClosedRange<Int>
        let full: ClosedRange<Int>
        let modes: ClosedRange<Int>
        let fixed: ClosedRange<Int>
        let limit: ClosedRange<Int>
        let binds: Bool
        let crowns: ClosedRange<Int>
        let halfWidth: ClosedRange<Int>
        let lids: ClosedRange<Int>
        let moves: ClosedRange<Int>
    }

    /// The band shapes of spec clarification 2 (the "Band shapes" table; half-widths of the second pass).
    static let shapes: [Shape] = [
        Shape(name: "b1", rings: [8], slots: 1...1, adjustable: 1...1, full: 0...0, modes: 1...1, fixed: 0...0,
              limit: 1...2, binds: false, crowns: 1...2, halfWidth: 4...12, lids: 0...0, moves: 1...3),
        Shape(name: "b2", rings: [8], slots: 2...2, adjustable: 2...2, full: 0...0, modes: 1...1, fixed: 0...0,
              limit: 2...2, binds: false, crowns: 2...3, halfWidth: 4...12, lids: 0...1, moves: 2...5),
        Shape(name: "b3", rings: [8, 12], slots: 2...3, adjustable: 2...2, full: 1...1, modes: 2...3, fixed: 0...1,
              limit: 2...2, binds: false, crowns: 2...4, halfWidth: 3...8, lids: 1...2, moves: 3...7),
        Shape(name: "b4", rings: [12], slots: 3...3, adjustable: 2...3, full: 1...2, modes: 2...4, fixed: 0...1,
              limit: 2...3, binds: true, crowns: 3...5, halfWidth: 2...6, lids: 1...3, moves: 4...9),
        Shape(name: "b5", rings: [12, 16], slots: 3...4, adjustable: 3...3, full: 1...2, modes: 2...5, fixed: 0...1,
              limit: 2...3, binds: true, crowns: 4...6, halfWidth: 2...6, lids: 2...4, moves: 5...12),
    ]

    struct Draft {
        var rings: Int
        var limit: Int
        var pump: Int
        var kinds: [SlotKind]
        var modes: [[Int]]
        var target: [DrumTerm]
        var start: [DrumTerm]
        var crowns: [FountainCrown]
        var lids: [FountainLid]
        var largestHalfWidth: Int
    }

    static func shuffled<T>(_ values: [T], _ random: inout SeededRandom) -> [T] {
        var result: [T] = values
        for index in stride(from: result.count - 1, to: 0, by: -1) { result.swapAt(index, random.int(0...index)) }
        return result
    }

    /// One rough draft (target, crowns, lids; no start yet), or nil when the draw fails a rule.
    static func draw(_ shape: Shape, _ random: inout SeededRandom) -> Draft? {
        let rings: Int = shape.rings[random.int(0...(shape.rings.count - 1))]
        let slots: Int = random.int(shape.slots)
        let fixed: Int = random.int(shape.fixed)
        let adjustable: Int = slots - fixed
        guard shape.adjustable.contains(adjustable) else { return nil }
        let full: Int = min(random.int(shape.full), adjustable)
        guard shape.full.contains(full) else { return nil }
        var kinds: [SlotKind] = Array(repeating: .full, count: full)
            + Array(repeating: .amplitude, count: adjustable - full) + Array(repeating: .fixed, count: fixed)
        kinds = shuffled(kinds, &random)
        let limit: Int = random.int(shape.limit)
        var modes: [[Int]] = []
        var target: [DrumTerm] = []
        var pool: [Int] = shuffled(Array(1...5), &random)
        for kind in kinds {
            let list: [Int]
            if kind == .fixed {
                list = [random.int(1...5)]
            } else {
                let count: Int = kind == .full ? random.int(shape.modes) : 1
                guard pool.count >= count else { return nil }
                list = Array(pool.prefix(count)).sorted()
                pool.removeFirst(count)
            }
            modes.append(list)
            var level: Int = random.int(-limit...limit)
            if kind != .amplitude && level == 0 { level = random.int(0...1) == 0 ? 1 : -1 }
            target.append(DrumTerm(mode: list[random.int(0...(list.count - 1))], level: level))
        }
        var adjustableSum: Int = 0
        var nonzero: Bool = false
        var free: Int = 0
        for index in 0..<kinds.count {
            if kinds[index] == .fixed {
                free += abs(target[index].level)
            } else {
                free += limit
                adjustableSum += abs(target[index].level)
                if target[index].level != 0 { nonzero = true }
            }
        }
        guard nonzero else { return nil }
        var fixedSum: Int = 0
        for index in 0..<kinds.count where kinds[index] == .fixed { fixedSum += abs(target[index].level) }
        let used: Int = adjustableSum + fixedSum
        let pump: Int
        if shape.binds {
            guard used <= free - 1, free - 1 >= 1 else { return nil }
            pump = random.int(max(used, 1)...(free - 1))
        } else {
            pump = free
        }
        guard BesselFountainLevel.pumpRange.contains(pump) else { return nil }
        guard let heights = DrumModes.profile(rings: rings, terms: target) else { return nil }
        var candidates: [Int] = []
        for ring in 0..<rings where heights[ring] != 0 && (shape.binds || heights[ring] > 0) { candidates.append(ring) }
        let crownCount: Int = random.int(shape.crowns)
        guard candidates.count >= crownCount else { return nil }
        var crowns: [FountainCrown] = []
        for ring in shuffled(candidates, &random).prefix(crownCount).sorted() {
            let half: Int = 32 * random.int(shape.halfWidth)
            let low: Int = max(heights[ring] - half, -BesselFountainLevel.heightBound)
            let high: Int = min(heights[ring] + half, BesselFountainLevel.heightBound)
            crowns.append(FountainCrown(ring: ring, low: low, high: high))
        }
        var lids: [FountainLid] = []
        for _ in 0..<random.int(shape.lids) {
            let first: Int = random.int(0...(rings - 1))
            let last: Int = min(first + random.int(0...2), rings - 1)
            var top: Int = heights[first]
            for ring in first...last { top = max(top, heights[ring]) }
            let ceiling: Int = min(top + 32 * random.int(2...8), BesselFountainLevel.heightBound)
            let lid = FountainLid(first: first, last: last, ceiling: ceiling)
            if lids.contains(lid) { return nil }
            lids.append(lid)
        }
        lids.sort { ($0.first, $0.last) < ($1.first, $1.last) }
        return Draft(rings: rings, limit: limit, pump: pump, kinds: kinds, modes: modes, target: target,
                     start: target, crowns: crowns, lids: lids, largestHalfWidth: 32 * shape.halfWidth.upperBound)
    }

    static func level(_ draft: Draft) -> BesselFountainLevel? {
        var slots: [FountainSlot] = []
        for index in 0..<draft.kinds.count {
            slots.append(FountainSlot(kind: draft.kinds[index], modes: draft.modes[index],
                                      mode: draft.start[index].mode, level: draft.start[index].level))
        }
        return try? BesselFountainLevel(id: "bf-probe", rings: draft.rings, limit: draft.limit, pump: draft.pump,
                                        slots: slots, crowns: draft.crowns, lids: draft.lids, budget: 60)
    }

    /// Draws the start (at most 64 draws) so that the step count to the target is in the band's range.
    static func placeStart(_ shape: Shape, _ draft: inout Draft, _ random: inout SeededRandom) -> Bool {
        let targetSetting = FountainSetting(slots: draft.target)
        for _ in 0..<64 {
            var start: [DrumTerm] = draft.target
            var used: Int = 0
            for index in 0..<draft.kinds.count {
                if draft.kinds[index] != .fixed {
                    let list: [Int] = draft.modes[index]
                    let position: Int = list.firstIndex(of: draft.target[index].mode) ?? 0
                    let half: Int = list.count / 2
                    let shift: Int = draft.kinds[index] == .full ? random.int(-half...half) : 0
                    let mode: Int = list[((position + shift) % list.count + list.count) % list.count]
                    start[index] = DrumTerm(mode: mode, level: random.int(-draft.limit...draft.limit))
                }
                used += abs(start[index].level)
            }
            if used > draft.pump || start == draft.target { continue }
            var candidate: Draft = draft
            candidate.start = start
            guard let level = level(candidate) else { continue }
            guard let steps = BesselFountainSolver.stepCount(level, from: FountainSetting(slots: start),
                                                             to: targetSetting) else { continue }
            if shape.moves.contains(steps) {
                draft = candidate
                return true
            }
        }
        return false
    }

    struct Tally {
        var drafts = 0
        var noStart = 0
        var invalid = 0
        var unique = 0
        var ambiguous = 0
        var cancelled = 0
        var uncertified = 0
        var undecided = 0
        var outOfBand = 0
        var otherTarget = 0
        var noContrast = 0
        var repairs = 0
        var maxWork = 0
        var maxEntries = 0
        var maxSettings = 0
        var works: [Int] = []
        var steps: [Int] = []
    }

    /// Solves `draft`, repairing up to the crown maximum; updates `tally`.
    static func evaluate(_ shape: Shape, _ start: Draft, _ tally: inout Tally) {
        var draft: Draft = start
        while true {
            guard let level = level(draft) else { tally.invalid += 1; return }
            let result: FountainSolverResult
            do { result = try BesselFountainSolver.solve(level) } catch { tally.invalid += 1; return }
            guard case let .solved(witness) = result else {
                if case .undecided = result { tally.undecided += 1 } else { tally.invalid += 1 }
                return
            }
            var settings: Int = 1
            for slot in level.adjustableSlots { settings *= BesselFountainBasin.domain(level, slot: slot).count }
            tally.maxSettings = max(tally.maxSettings, settings)
            tally.maxWork = max(tally.maxWork, witness.work)
            guard let certificate = witness.certificate else { tally.uncertified += 1; return }
            tally.maxEntries = max(tally.maxEntries, certificate.entries.count)
            if witness.raisingSettings == 1 {
                if witness.target.slots != draft.target { tally.otherTarget += 1; return }
                if witness.contrast == nil { tally.noContrast += 1; return }
                tally.works.append(witness.work)
                tally.steps.append(witness.stepCount)
                if shape.moves.contains(witness.stepCount) { tally.unique += 1 } else { tally.outOfBand += 1 }
                return
            }
            let adjustable: [Int] = level.adjustableSlots
            var targetVector: [Int] = []
            for slot in adjustable {
                targetVector.append(BesselFountainBasin.domain(level, slot: slot).firstIndex(of: draft.target[slot])
                                    ?? -1)
            }
            guard let competitor = certificate.solutions.first(where: { $0 != targetVector }) else {
                tally.ambiguous += 1
                return
            }
            var other: [DrumTerm] = draft.target
            for position in 0..<adjustable.count {
                other[adjustable[position]] = BesselFountainBasin.domain(level, slot: adjustable[position])[
                    competitor[position]]
            }
            guard let want = DrumModes.profile(rings: draft.rings, terms: draft.target),
                  let got = DrumModes.profile(rings: draft.rings, terms: other) else { tally.invalid += 1; return }
            var ring: Int? = nil
            for k in 0..<draft.rings where want[k] != got[k] {
                ring = k
                break
            }
            guard let place = ring else { tally.cancelled += 1; return }
            let half: Int = min(draft.largestHalfWidth, abs(want[place] - got[place]) - 1)
            let crown = FountainCrown(ring: place, low: want[place] - half, high: want[place] + half)
            if let existing = draft.crowns.firstIndex(where: { $0.ring == place }) {
                draft.crowns[existing] = crown
            } else {
                guard draft.crowns.count < shape.crowns.upperBound else { tally.ambiguous += 1; return }
                draft.crowns.append(crown)
                draft.crowns.sort { $0.ring < $1.ring }
            }
            tally.repairs += 1
        }
    }

    @Test(arguments: [0, 1, 2, 3, 4])
    func probeBand(_ band: Int) {
        let shape: Shape = Self.shapes[band]
        var random = SeededRandom(seed: 0x6266_7072_6F62_6500 &+ UInt64(band))
        var tally = Tally()
        var attempts: Int = 0
        while tally.drafts < 60 && attempts < 20_000 {
            attempts += 1
            guard var draft = Self.draw(shape, &random) else { continue }
            guard Self.placeStart(shape, &draft, &random) else { tally.noStart += 1; continue }
            tally.drafts += 1
            Self.evaluate(shape, draft, &tally)
        }
        let works: [Int] = tally.works.sorted()
        let median: Int = works.isEmpty ? 0 : works[works.count / 2]
        var histogram: [Int: Int] = [:]
        for step in tally.steps { histogram[step, default: 0] += 1 }
        let stepText: String = histogram.keys.sorted().map { "\($0):\(histogram[$0] ?? 0)" }.joined(separator: " ")
        print("PROBE \(shape.name) attempts=\(attempts) drafts=\(tally.drafts) noStart=\(tally.noStart) "
              + "unique=\(tally.unique) outOfBand=\(tally.outOfBand) ambiguous=\(tally.ambiguous) "
              + "cancelled=\(tally.cancelled) otherTarget=\(tally.otherTarget) noContrast=\(tally.noContrast) "
              + "uncertified=\(tally.uncertified) undecided=\(tally.undecided) invalid=\(tally.invalid) "
              + "repairs=\(tally.repairs) medianWork=\(median) maxWork=\(tally.maxWork) "
              + "maxEntries=\(tally.maxEntries) maxSettings=\(tally.maxSettings) steps=[\(stepText)]")
        #expect(tally.drafts > 0)
    }
}
