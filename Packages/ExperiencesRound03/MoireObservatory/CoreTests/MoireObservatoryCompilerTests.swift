// MoireObservatoryCompilerTests — feature R03-G22-03 T-R03G2203-006, -010, -011, -014, -016
// (FR-R03G2203-003, -004, -005, -007 … -009, -012; SC-R03G2203-003, -007). Manifest checks, the draft, the repair, the
// start, the acceptance, the geometry key, the authored recipes and the compile refusals. Nothing here reads the
// stored catalog.
//
// Every expected value comes from the contract, the data model or the lead's independent Python model (labelled
// MODEL), never from the compiler. The probe seeds are `derive(0x2203 ^ (band + 1), attempt)` with the 0-based band.
//
// The separator rule (FR-R03G2203-004) is checked against model step logs: "t3.3/7" adds target (3, 3) and leaves 7
// revealing settings, "f1.6/1" adds forbidden point (1, 6) and leaves 1, "l0" locks layer 0. On some rows the choice
// hangs on one part of the rule alone: the fewest revealing settings (few 30, one 13), targets before forbidden points
// (few 13 and 64, two 32, 36 and 152) or the lowest row-major point (few 13 and 56, far 7).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// One first draft of the model (slot 2, attempt 0 of a band).
struct MoireFirstDraft: Sendable {
    let levelSeed: UInt64
    let width: Int
    let height: Int
    let periods: [Int]
    let locked: [Int]
    let line: String
    let anchor: [Int]
    let targets: [[Int]]
    let forbidden: [[Int]]
    let allowance: Int
    let draftDraws: Int
    let attemptDraws: Int
    let verdict: String
}

/// The band shapes of the repair rows: loosened copies of band index 2's or 3's shape, or the shape itself.
enum MoireRepairShape: String, Sendable {
    case few, one, two, far, bare, band3, band4
}

/// One repair of the model: the step log from the draft of a probe attempt.
struct MoireRepairRow: Sendable, CustomTestStringConvertible {
    let shape: MoireRepairShape
    let attempt: Int
    let revealing: Int
    let steps: String
    let settles: Bool

    var testDescription: String { "\(shape.rawValue) attempt \(attempt)" }
}

/// One authored level of the model.
struct MoireAuthoredRow: Sendable {
    let id: String
    let fingerprint: String
    let key: String
    let target: String
    let edits: String
    let ideas: String
    let repairs: Int
    let work: Int
}

/// A drawn sky restated for the tests, compared field by field with the compiler's draft.
struct MoirePlainDraft {
    var width: Int = 0
    var height: Int = 0
    var periods: [Int] = []
    var locked: [Int] = []
    var rotations: [Int] = []
    var offsets: [Int] = []
    var anchor: MoirePoint = MoirePoint(x: 0, y: 0)
    var targets: [MoirePoint] = []
    var forbidden: [MoirePoint] = []
    var allowance: Int = 0
    var stars: [MoirePoint] = []
}

/// The plain models of this suite: the draft order of research D3, lit sets, sky images and shape copies, written with
/// the literal normals of ``IndependentSky`` and no compiler or sky code.
enum MoireCompilerModel {
    typealias Level = MoireObservatoryLevel
    typealias Shape = MoireObservatoryBandShape
    typealias Manifest = MoireObservatoryCurriculumManifest
    typealias Compiler = MoireObservatoryCompiler

    /// The seed of probe attempt `attempt` of band index `band`.
    static func probeSeed(band: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(0x2203 ^ UInt64(band + 1), index: UInt64(attempt))
    }

    /// "accepted" or the rejection's reason.
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The generator of `seed` after `draws` values.
    static func advanced(_ seed: UInt64, draws: Int) -> SeededRandom {
        var random: SeededRandom = SeededRandom(seed: seed)
        for _ in 0..<draws { _ = random.next() }
        return random
    }

    /// `base` with the given fields replaced.
    static func shape(_ base: Shape, name: String? = nil, layers: Int? = nil, prelocked: Int? = nil,
                      mostLocked: Int? = nil, sides: ClosedRange<Int>? = nil, periods: ClosedRange<Int>? = nil,
                      targets: ClosedRange<Int>? = nil, mostAllowance: Int? = nil, mostForbidden: Int? = nil,
                      moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil,
                      ideas: [MoireObservatoryIdea]? = nil) -> Shape {
        Shape(name: name ?? base.name, layers: layers ?? base.layers, prelocked: prelocked ?? base.prelocked,
              mostLocked: mostLocked ?? base.mostLocked, sides: sides ?? base.sides, periods: periods ?? base.periods,
              targets: targets ?? base.targets, mostAllowance: mostAllowance ?? base.mostAllowance,
              mostForbidden: mostForbidden ?? base.mostForbidden, moves: moves ?? base.moves,
              slack: slack ?? base.slack, attempts: attempts ?? base.attempts, ideas: ideas ?? base.ideas)
    }

    /// The shape of a repair row and the band index of its probe seeds.
    static func repairShape(_ kind: MoireRepairShape) -> (shape: Shape, band: Int) {
        let shapes: [Shape] = Manifest.standard.shapes
        let open: Shape = shape(shapes[2], prelocked: 0, mostLocked: 1, sides: 5...8, periods: 3...4, targets: 1...8,
                                mostAllowance: 8, mostForbidden: 8, moves: 3...6)
        switch kind {
        case .few: return (shape(open, targets: 1...3, mostAllowance: 4, mostForbidden: 3), 2)
        case .one: return (shape(open, mostLocked: 2, targets: 1...1), 2)
        case .two: return (shape(open, layers: 2, mostLocked: 0, targets: 1...4), 2)
        case .far: return (shape(open, sides: 8...12, periods: 4...6, targets: 1...2), 2)
        case .bare: return (shape(open, mostLocked: 3, targets: 1...1, mostForbidden: 0), 2)
        case .band3: return (shapes[2], 2)
        case .band4: return (shapes[3], 3)
        }
    }

    /// The cells (y · width + x, ascending) a layer lights on a plain sky.
    static func litCells(width: Int, height: Int, period: Int, rotation: Int, offset: Int) -> [Int] {
        let a: Int = IndependentSky.normals[rotation].0
        let b: Int = IndependentSky.normals[rotation].1
        var cells: [Int] = []
        for y in 0..<height {
            for x in 0..<width where IndependentSky.residue(a * x + b * y + offset, period) == 0 {
                cells.append(y * width + x)
            }
        }
        return cells
    }

    /// The rotations whose family of lit sets (one per offset) no other rotation has on this sky.
    static func plainPool(width: Int, height: Int, period: Int) -> [Int] {
        var families: [Set<[Int]>] = []
        for rotation in 0..<8 {
            var family: Set<[Int]> = []
            for offset in 0..<period {
                family.insert(litCells(width: width, height: height, period: period, rotation: rotation,
                                       offset: offset))
            }
            families.append(family)
        }
        var pool: [Int] = []
        for rotation in 0..<8 {
            var shared: Bool = false
            for other in 0..<8 where other != rotation && families[other] == families[rotation] { shared = true }
            if !shared { pool.append(rotation) }
        }
        return pool
    }

    /// The `size`-element subsets of 0 ..< `count`, lexicographic.
    static func combinations(_ count: Int, _ size: Int) -> [[Int]] {
        if size == 0 { return [[]] }
        var result: [[Int]] = []
        for smaller in combinations(count, size - 1) {
            let first: Int = (smaller.last ?? -1) + 1
            for next in first..<max(first, count) { result.append(smaller + [next]) }
        }
        return result
    }

    /// `count` points drawn from `pool` one at a time without replacement, then sorted row-major.
    static func picked(_ count: Int, from pool: [MoirePoint], random: inout SeededRandom) -> [MoirePoint] {
        var rest: [MoirePoint] = pool
        var chosen: Set<MoirePoint> = []
        for _ in 0..<count { chosen.insert(rest.remove(at: random.int(0...(rest.count - 1)))) }
        var sorted: [MoirePoint] = []
        for point in pool where chosen.contains(point) { sorted.append(point) }
        return sorted
    }

    /// The draft restated from research D3, steps 1 … 8.
    static func draft(_ shape: Shape, random: inout SeededRandom) -> (draft: MoirePlainDraft, reason: String?) {
        let pools: [Int: [Int]] = [3: [0, 4], 4: [0, 2, 4, 6], 5: [0, 2, 4, 6], 6: [0, 1, 2, 3, 4, 5, 6, 7]]
        var sky: MoirePlainDraft = MoirePlainDraft()
        sky.width = random.int(shape.sides)
        sky.height = random.int(shape.sides)
        for _ in 0..<shape.layers { sky.periods.append(random.int(shape.periods)) }
        let sets: [[Int]] = combinations(shape.layers, shape.prelocked)
        sky.locked = sets[random.int(0...(sets.count - 1))]
        for layer in 0..<shape.layers {
            if sky.locked.contains(layer) {
                sky.rotations.append(random.int(0...7))
            } else {
                let pool: [Int] = pools[sky.periods[layer]] ?? []
                sky.rotations.append(pool[random.int(0...(pool.count - 1))])
            }
        }
        let x: Int = random.int(0...(sky.width - 1))
        let y: Int = random.int(0...(sky.height - 1))
        sky.anchor = MoirePoint(x: x, y: y)
        var lit: [Set<Int>] = []
        for layer in 0..<shape.layers {
            let normal: (Int, Int) = IndependentSky.normals[sky.rotations[layer]]
            let offset: Int = IndependentSky.residue(-(normal.0 * x + normal.1 * y), sky.periods[layer])
            sky.offsets.append(offset)
            lit.append(Set(litCells(width: sky.width, height: sky.height, period: sky.periods[layer],
                                    rotation: sky.rotations[layer], offset: offset)))
        }
        var dark: [MoirePoint] = []
        for cell in 0..<(sky.width * sky.height) {
            var count: Int = 0
            for cells in lit where cells.contains(cell) { count += 1 }
            let point: MoirePoint = MoirePoint(x: cell % sky.width, y: cell / sky.width)
            if count == lit.count { sky.stars.append(point) } else { dark.append(point) }
        }
        let stars: Int = sky.stars.count
        if stars > shape.targets.upperBound + shape.mostAllowance { return (sky, "strays") }
        if stars < shape.targets.lowerBound { return (sky, "sparse") }
        let least: Int = max(shape.targets.lowerBound, stars - shape.mostAllowance)
        let count: Int = random.int(least...min(shape.targets.upperBound, stars))
        sky.targets = picked(count, from: sky.stars, random: &random)
        sky.allowance = stars - count
        let veils: Int = random.int(0...min(2, shape.mostForbidden))
        sky.forbidden = picked(veils, from: dark, random: &random)
        return (sky, nil)
    }

    /// The drafts of the first `attempts` probe attempts of a band, with the generator after each.
    static func drafts(band: Int, attempts: Int) -> [(attempt: Int, draft: Compiler.Draft, random: SeededRandom)] {
        var list: [(attempt: Int, draft: Compiler.Draft, random: SeededRandom)] = []
        for attempt in 0..<attempts {
            var random: SeededRandom = SeededRandom(seed: probeSeed(band: band, attempt: attempt))
            if case .success(let draft) = Compiler.draft(Manifest.standard.shapes[band], random: &random) {
                list.append((attempt: attempt, draft: draft, random: random))
            }
        }
        return list
    }

    /// The free layers of a draft, ascending.
    static func freeLayers(_ draft: Compiler.Draft) -> [Int] {
        var free: [Int] = []
        for layer in 0..<draft.periods.count where !draft.locked.contains(layer) { free.append(layer) }
        return free
    }

    /// The [rotation, offset, …] vector of the free layers of `setting`.
    static func vector(_ draft: Compiler.Draft, _ setting: MoireSetting) -> [Int] {
        var values: [Int] = []
        for layer in freeLayers(draft) {
            values.append(setting.rotations[layer])
            values.append(setting.offsets[layer])
        }
        return values
    }

    /// The level of `draft` with `start`; throws the level's own refusal.
    static func level(_ draft: Compiler.Draft, start: MoireSetting,
                      id: String) throws(MoireObservatoryError) -> Level {
        var xs: [[Int]] = [[], []]
        var ys: [[Int]] = [[], []]
        for point in draft.targets {
            xs[0].append(point.x)
            ys[0].append(point.y)
        }
        for point in draft.forbidden {
            xs[1].append(point.x)
            ys[1].append(point.y)
        }
        return try Level(id: id, width: draft.width, height: draft.height, periods: draft.periods,
                         rotations: start.rotations, offsets: start.offsets, locked: draft.locked, targetX: xs[0],
                         targetY: ys[0], forbiddenX: xs[1], forbiddenY: ys[1], allowance: draft.allowance, budget: 40)
    }

    /// The carrier level (research D2): the hidden setting with the first free layer's offset moved one step on.
    static func carrier(_ draft: Compiler.Draft) throws(MoireObservatoryError) -> Level {
        var offsets: [Int] = draft.hidden.offsets
        let first: Int = freeLayers(draft).first ?? 0
        offsets[first] = (offsets[first] + 1) % draft.periods[first]
        return try level(draft, start: MoireSetting(rotations: draft.hidden.rotations, offsets: offsets),
                         id: "mo-probe")
    }

    /// The point `point` of a width × height sky under `symmetry` (y down, quarter turns clockwise).
    static func image(_ point: MoirePoint, width: Int, height: Int, _ symmetry: GridSymmetry) -> MoirePoint {
        let right: Int = width - 1 - point.x
        let below: Int = height - 1 - point.y
        switch symmetry {
        case .identity: return point
        case .quarterTurn: return MoirePoint(x: below, y: point.x)
        case .halfTurn: return MoirePoint(x: right, y: below)
        case .threeQuarterTurn: return MoirePoint(x: point.y, y: right)
        case .mirrorRows: return MoirePoint(x: point.x, y: below)
        case .mirrorColumns: return MoirePoint(x: right, y: point.y)
        case .transpose: return MoirePoint(x: point.y, y: point.x)
        case .antiTranspose: return MoirePoint(x: below, y: right)
        }
    }

    /// Whether `symmetry` exchanges the sky's sides.
    static func swapsSides(_ symmetry: GridSymmetry) -> Bool {
        symmetry == .quarterTurn || symmetry == .threeQuarterTurn || symmetry == .transpose
            || symmetry == .antiTranspose
    }

    /// The images of `points`, row-major.
    static func images(_ points: [MoirePoint], of level: Level, _ symmetry: GridSymmetry) -> [MoirePoint] {
        var result: [MoirePoint] = []
        for point in points { result.append(image(point, width: level.width, height: level.height, symmetry)) }
        return result.sorted { (a: MoirePoint, b: MoirePoint) -> Bool in a.y != b.y ? a.y < b.y : a.x < b.x }
    }

    /// The least (rotation, offset) lighting the image of the points a dial of layer `layer` lights; nil when none.
    static func imageDial(_ level: Level, layer: Int, rotation: Int, offset: Int,
                          _ symmetry: GridSymmetry) -> (rotation: Int, offset: Int)? {
        let period: Int = level.periods[layer]
        let swaps: Bool = swapsSides(symmetry)
        let width: Int = swaps ? level.height : level.width
        let height: Int = swaps ? level.width : level.height
        var wanted: [Int] = []
        for cell in litCells(width: level.width, height: level.height, period: period, rotation: rotation,
                             offset: offset) {
            let point: MoirePoint = image(MoirePoint(x: cell % level.width, y: cell / level.width),
                                          width: level.width, height: level.height, symmetry)
            wanted.append(point.y * width + point.x)
        }
        wanted.sort()
        for turn in 0..<8 {
            for shift in 0..<period where litCells(width: width, height: height, period: period, rotation: turn,
                                                   offset: shift) == wanted {
                return (turn, shift)
            }
        }
        return nil
    }

    /// The image of every dial of `setting`.
    static func image(_ level: Level, _ setting: MoireSetting, _ symmetry: GridSymmetry) throws -> MoireSetting {
        var rotations: [Int] = []
        var offsets: [Int] = []
        for layer in 0..<level.periods.count {
            let found: (rotation: Int, offset: Int)? = imageDial(level, layer: layer,
                                                                 rotation: setting.rotations[layer],
                                                                 offset: setting.offsets[layer], symmetry)
            let dial: (rotation: Int, offset: Int) = try #require(found)
            rotations.append(dial.rotation)
            offsets.append(dial.offset)
        }
        return MoireSetting(rotations: rotations, offsets: offsets)
    }

    /// The whole image of a level: sky, points and stored dials, id "mo-key" and budget 40.
    static func image(_ level: Level, _ symmetry: GridSymmetry) throws -> Level {
        let start: MoireSetting = try image(level, level.startSetting, symmetry)
        let targets: [MoirePoint] = images(level.targets, of: level, symmetry)
        let forbidden: [MoirePoint] = images(level.forbidden, of: level, symmetry)
        let swaps: Bool = swapsSides(symmetry)
        return try Level(id: "mo-key", width: swaps ? level.height : level.width,
                         height: swaps ? level.width : level.height, periods: level.periods,
                         rotations: start.rotations, offsets: start.offsets, locked: level.locked,
                         targetX: targets.map(\.x), targetY: targets.map(\.y), forbiddenX: forbidden.map(\.x),
                         forbiddenY: forbidden.map(\.y), allowance: level.allowance, budget: 40)
    }

    /// `level` with its layers renumbered: new layer i is old layer order[i].
    static func relabeled(_ level: Level, order: [Int]) throws -> Level {
        var periods: [Int] = []
        var rotations: [Int] = []
        var offsets: [Int] = []
        var locked: [Int] = []
        for index in 0..<order.count {
            periods.append(level.periods[order[index]])
            rotations.append(level.rotations[order[index]])
            offsets.append(level.offsets[order[index]])
            if level.locked.contains(order[index]) { locked.append(index) }
        }
        return try Level(id: level.id, width: level.width, height: level.height, periods: periods,
                         rotations: rotations, offsets: offsets, locked: locked, targetX: level.targetX,
                         targetY: level.targetY, forbiddenX: level.forbiddenX, forbiddenY: level.forbiddenY,
                         allowance: level.allowance, budget: level.budget)
    }

    /// The edits as "l0r4 l1o2".
    static func text(_ edits: [MoireDialEdit]) -> String {
        var parts: [String] = []
        for edit in edits { parts.append("l\(edit.layer)\(edit.dial == .rotation ? "r" : "o")\(edit.value)") }
        return parts.joined(separator: " ")
    }

    /// The ideas' raw values, sorted, joined by "+".
    static func text(_ ideas: Set<MoireObservatoryIdea>) -> String {
        var names: [String] = []
        for idea in ideas { names.append(idea.rawValue) }
        return names.sorted().joined(separator: "+")
    }

    /// The number of dials in which two settings differ.
    static func distance(_ a: MoireSetting, _ b: MoireSetting) -> Int {
        var count: Int = 0
        for layer in 0..<a.rotations.count {
            if a.rotations[layer] != b.rotations[layer] { count += 1 }
            if a.offsets[layer] != b.offsets[layer] { count += 1 }
        }
        return count
    }
}

@Suite struct MoireObservatoryCompilerTests {
    typealias Compiler = MoireObservatoryCompiler
    typealias Model = MoireCompilerModel
    typealias Fixtures = MoireObservatoryFixtures
    typealias Manifest = MoireObservatoryCurriculumManifest
    typealias Shape = MoireObservatoryBandShape
    typealias Recipe = MoireObservatoryRecipe
    typealias Failure = MoireObservatoryCurriculumError
    typealias Idea = MoireObservatoryIdea
    typealias Level = MoireObservatoryLevel

    /// The five first drafts (MODEL; contract §Fixtures). Band index 1 is refused before its targets.
    static let firstDrafts: [MoireFirstDraft] = [
        MoireFirstDraft(levelSeed: 0xbf85_5090_1cb2_39e8, width: 4, height: 4, periods: [4, 3], locked: [],
                        line: "6/2,0/0", anchor: [0, 2], targets: [[3, 1], [0, 2]], forbidden: [], allowance: 0,
                        draftDraws: 13, attemptDraws: 21, verdict: "accepted"),
        MoireFirstDraft(levelSeed: 0x0f06_e25b_6c0a_1b33, width: 0, height: 0, periods: [], locked: [], line: "",
                        anchor: [], targets: [], forbidden: [], allowance: 0, draftDraws: 11, attemptDraws: 11,
                        verdict: "strays"),
        MoireFirstDraft(levelSeed: 0xf17f_cad1_7987_f00d, width: 8, height: 7, periods: [4, 4, 4], locked: [2],
                        line: "6/3,0/3,1/0", anchor: [5, 6], targets: [[1, 2], [1, 6]], forbidden: [[7, 1]],
                        allowance: 2, draftDraws: 16, attemptDraws: 16, verdict: "ambiguous"),
        MoireFirstDraft(levelSeed: 0x3e38_7615_caea_ede9, width: 12, height: 11, periods: [6, 3, 4], locked: [],
                        line: "0/5,0/2,6/2", anchor: [7, 9], targets: [[7, 1], [1, 3], [7, 5], [7, 9]],
                        forbidden: [[11, 6]], allowance: 1, draftDraws: 18, attemptDraws: 146, verdict: "outOfBand"),
        MoireFirstDraft(levelSeed: 0xb94f_95ca_8fe7_e097, width: 11, height: 10, periods: [5, 3, 5, 4], locked: [3],
                        line: "2/1,0/2,6/4,0/0", anchor: [4, 0], targets: [[4, 0], [4, 5]],
                        forbidden: [[1, 1], [6, 4]], allowance: 0, draftDraws: 19, attemptDraws: 19,
                        verdict: "ambiguous"),
    ]

    /// Repairs step by step (MODEL; the header names the deciding rule of a row). one 3 … 23: up to seven rounds of
    /// forbidden points and locks; bare: a third lock is never taken with one free layer left.
    static let repairRows: [MoireRepairRow] = [
        MoireRepairRow(shape: .few, attempt: 13, revealing: 2, steps: "t3.3/1", settles: true),
        MoireRepairRow(shape: .few, attempt: 30, revealing: 457, steps: "t3.3/7 l1", settles: true),
        MoireRepairRow(shape: .few, attempt: 56, revealing: 3, steps: "f1.6/1", settles: true),
        MoireRepairRow(shape: .few, attempt: 64, revealing: 482, steps: "t2.1/4 t5.0/1", settles: true),
        MoireRepairRow(shape: .one, attempt: 3, revealing: 475, steps: "l2 f0.0/62 f0.1/61 l1", settles: false),
        MoireRepairRow(shape: .one, attempt: 11, revealing: 512, steps: "l2 l1 f5.2/5 f5.0/2 f5.1/1", settles: true),
        MoireRepairRow(shape: .one, attempt: 13, revealing: 499,
                       steps: "f2.0/308 f5.0/182 f5.3/127 f5.6/64 f5.1/63 l0 l2", settles: true),
        MoireRepairRow(shape: .one, attempt: 23, revealing: 495,
                       steps: "f0.0/309 f0.2/282 f0.1/281 f4.0/221 l0 l1", settles: true),
        MoireRepairRow(shape: .two, attempt: 32, revealing: 2, steps: "t0.3/1", settles: true),
        MoireRepairRow(shape: .two, attempt: 36, revealing: 3, steps: "t1.3/1", settles: true),
        MoireRepairRow(shape: .two, attempt: 152, revealing: 37, steps: "t1.3/4 t4.4/1", settles: true),
        MoireRepairRow(shape: .two, attempt: 289, revealing: 4, steps: "f2.0/3", settles: false),
        MoireRepairRow(shape: .far, attempt: 5, revealing: 501, steps: "t8.5/5 l0", settles: false),
        MoireRepairRow(shape: .far, attempt: 7, revealing: 7, steps: "f7.1/5 f7.2/4 f2.1/2 f7.3/1", settles: true),
        MoireRepairRow(shape: .far, attempt: 244, revealing: 64, steps: "f2.1/40 l1 f4.3/4", settles: false),
        MoireRepairRow(shape: .bare, attempt: 0, revealing: 450, steps: "l1 l2", settles: false),
        MoireRepairRow(shape: .bare, attempt: 3, revealing: 511, steps: "l2 l1", settles: false),
        MoireRepairRow(shape: .band3, attempt: 131, revealing: 7, steps: "t1.5/1", settles: true),
        MoireRepairRow(shape: .band4, attempt: 17, revealing: 7, steps: "l0", settles: true),
        MoireRepairRow(shape: .band4, attempt: 19, revealing: 2, steps: "t5.1/1", settles: true),
        MoireRepairRow(shape: .band4, attempt: 20, revealing: 7, steps: "l0", settles: true),
    ]

    /// The ten authored levels (MODEL out.txt, authored lines and fixture fingerprints), in recipe order.
    static let authoredRows: [MoireAuthoredRow] = [
        MoireAuthoredRow(id: "mo-001",
                         fingerprint: "c01b626a3e3d35b960bfd5dab43b43ed8994135033a08fcb5a793be5abcdf67a",
                         key: "42df23e2b82a886e1278f9113b415714efc71ce9c9b8b0116d82607629abdf0d",
                         target: "4/1,0/0", edits: "l0r4", ideas: "turn", repairs: 0, work: 73),
        MoireAuthoredRow(id: "mo-002",
                         fingerprint: "e051cc0a7f32b2a7d60eddda2bf624717cf79632c098ef4b78041b085a5f7f30",
                         key: "08ecb7442ac39cd4512c6dc4e0fab5887e9595ab2e5197813acc6320074339a5",
                         target: "4/2,2/1", edits: "l0o2 l1o1", ideas: "slide", repairs: 0, work: 73),
        MoireAuthoredRow(id: "mo-021",
                         fingerprint: "f0fcf7f0a6a4e70a52c1483dbfc592c254520ca9000fb903f26a6771c2c909c0",
                         key: "42ed7330f57f763d7ab1947b6cd303e2eeb41334925c6316d321597408043fbe",
                         target: "0/0,0/0,4/2", edits: "l0r0 l0o0 l2r4", ideas: "slide+trio+turn", repairs: 0,
                         work: 105),
        MoireAuthoredRow(id: "mo-022",
                         fingerprint: "b3dc07a25eb8689b943b8f2f6396a340b3aedb7154c0e5acf2c6d901eb66881d",
                         key: "02a2acd4dad8e55a20c1a1089d1e33163d3b096f95ac0f97d9eb032f73708889",
                         target: "4/2,0/2,0/2", edits: "l0r4 l1r0 l2o2", ideas: "slide+trio+turn+veil", repairs: 0,
                         work: 105),
        MoireAuthoredRow(id: "mo-041",
                         fingerprint: "219b7e7b80eb0af633e0edd15ce1f15d6316f04befa4e6caccceee64f5fd7088",
                         key: "15daa0e153c60d0b9cebf0cfa23592254fc82eddef2a93b3e6fc954f9b428d14",
                         target: "0/1,3/3,0/2", edits: "l0r0 l0o1 l2r0 l2o2", ideas: "lock+slide+trio+turn+veil",
                         repairs: 0, work: 137),
        MoireAuthoredRow(id: "mo-042",
                         fingerprint: "aa6e8e5d15e7b90ee0d3dbae2a80b4dff3f03cf039f6df81712065f54152f6a5",
                         key: "76b0732b3269148bd83aafc46320e459a23b9ddc0d4d7f22f8cc7b40fe41990e",
                         target: "0/2,0/2,0/3", edits: "l1r0 l1o2 l2r0 l2o3",
                         ideas: "lock+slide+stray+trio+turn+veil", repairs: 0, work: 73),
        MoireAuthoredRow(id: "mo-061",
                         fingerprint: "85462a08192bb8fa97f4083a1c061d402c3226b41b592b71fa542fd18c01b8d8",
                         key: "025bd36282e80a536f2071a8452495dcf6199cb4f0df15fda17f34571f87516d",
                         target: "0/0,0/0,2/2", edits: "l0r0 l0o0 l1r0 l2r2 l2o2",
                         ideas: "slide+stray+trio+turn+veil+wide", repairs: 1, work: 105),
        MoireAuthoredRow(id: "mo-062",
                         fingerprint: "c8934db7f2635545b17e9320ce3fec2de81d69e599303c445a7a21674298ab44",
                         key: "322a66a3e5f754c0735b6fe52cd63778af10eb9b69a7a5cdae7b1f22381c8be2",
                         target: "1/0,0/1,0/1", edits: "l0o0 l1r0 l1o1 l2r0 l2o1",
                         ideas: "fine+slide+trio+turn+veil+wide", repairs: 0, work: 153),
        MoireAuthoredRow(id: "mo-081",
                         fingerprint: "b3e1ecf0a384d207a77c7e4b565ffb6b27e2f1a781c6ed91a27046dfdabbfe35",
                         key: "03d6a99da7b8ad4166f0e435cea4fc309c11d0f6f0758e837cb1f4d08aa16100",
                         target: "6/1,4/2,4/2,7/3", edits: "l0r6 l0o1 l1r4 l1o2 l2r4 l2o2",
                         ideas: "fine+lock+quartet+slide+trio+turn+veil+wide", repairs: 0, work: 105),
        MoireAuthoredRow(id: "mo-082",
                         fingerprint: "48ad8f99bcbb2847c1e9f4f80d9dcedfe92eda4fa88cef29a268b32c489c2f10",
                         key: "4e61eef1b809a9da6beef31ec69a822f620b8257b9d8ce9c3d8630ff9fc9cea5",
                         target: "0/0,0/0,0/0,3/0", edits: "l0r0 l0o0 l1r0 l1o0 l2r0 l2o0",
                         ideas: "cluster+fine+lock+quartet+slide+stray+trio+turn+veil+wide", repairs: 0, work: 121),
    ]

    // MARK: Helpers

    /// The curriculum error `body` throws, nil when it returns.
    static func refusal(_ body: () throws(Failure) -> Void) -> Failure? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// The error of a manifest made of the standard one with the given parts replaced; nil when it is accepted.
    static func manifestError(id: String? = nil, shapes: [Shape]? = nil, authored: [Recipe]? = nil) -> Failure? {
        let standard: Manifest = Manifest.standard
        return refusal { () throws(Failure) -> Void in
            _ = try Manifest(id: id ?? standard.id, seed: standard.seed, shapes: shapes ?? standard.shapes,
                             authored: authored ?? standard.authored)
        }
    }

    /// The error of compiling the whole catalog of `manifest`.
    static func compileError(_ manifest: Manifest) -> Failure? {
        refusal { () throws(Failure) -> Void in _ = try Compiler.compile(manifest) }
    }

    /// The error of compiling band index 0 of `manifest`.
    static func bandError(_ manifest: Manifest) -> Failure? {
        refusal { () throws(Failure) -> Void in _ = try Compiler.compileBand(manifest, band: 0) }
    }

    /// The standard manifest with recipe 0's search index replaced.
    static func manifest(firstSearch: Int) throws -> Manifest {
        let standard: Manifest = Manifest.standard
        var recipes: [Recipe] = standard.authored
        recipes[0] = Recipe(band: 0, position: 0, idea: recipes[0].idea, note: recipes[0].note, search: firstSearch)
        return try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes, authored: recipes)
    }

    /// The accepted candidate of recipe `index` alone.
    static func authored(_ index: Int) throws -> Compiler.Accepted {
        var seen: Set<String> = []
        return try Compiler.checkAuthored(Manifest.standard.authored[index], index: index,
                                          manifest: Manifest.standard, seen: &seen)
    }

    /// `level` with id "mo-key" and budget 40.
    static func keyed(_ level: Level) throws -> Level {
        try Level(id: "mo-key", width: level.width, height: level.height, periods: level.periods,
                  rotations: level.rotations, offsets: level.offsets, locked: level.locked, targetX: level.targetX,
                  targetY: level.targetY, forbiddenX: level.forbiddenX, forbiddenY: level.forbiddenY,
                  allowance: level.allowance, budget: 40)
    }

    /// The values as an array of integers (two bare array literals have no common type in an expectation).
    static func ints(_ values: Int...) -> [Int] { values }

    /// The points as [x, y] pairs.
    static func pairs(_ points: [MoirePoint]) -> [[Int]] {
        var list: [[Int]] = []
        for point in points { list.append([point.x, point.y]) }
        return list
    }

    // MARK: Manifest (T-R03G2203-006)

    @Test func standardManifestEqualsTheTables() {
        let manifest: Manifest = Manifest.standard
        #expect(manifest.id == "moire-observatory")
        #expect(manifest.seed == 0x0000_2882_fa55_8351)
        let shapes: [Shape] = [
            Shape(name: "first-light", layers: 2, prelocked: 0, mostLocked: 0, sides: 4...6, periods: 3...4,
                  targets: 1...4, mostAllowance: 0, mostForbidden: 0, moves: 1...2, slack: 3, attempts: 2_000,
                  ideas: [.turn, .slide]),
            Shape(name: "three-lattices", layers: 3, prelocked: 0, mostLocked: 0, sides: 5...7, periods: 3...4,
                  targets: 1...4, mostAllowance: 0, mostForbidden: 3, moves: 2...3, slack: 3, attempts: 4_000,
                  ideas: [.trio, .veil]),
            Shape(name: "locked-sky", layers: 3, prelocked: 1, mostLocked: 1, sides: 6...8, periods: 3...4,
                  targets: 2...4, mostAllowance: 2, mostForbidden: 4, moves: 4...4, slack: 3, attempts: 6_000,
                  ideas: [.lock, .stray]),
            Shape(name: "wide-field", layers: 3, prelocked: 0, mostLocked: 1, sides: 9...12, periods: 3...6,
                  targets: 2...4, mostAllowance: 3, mostForbidden: 5, moves: 5...5, slack: 2, attempts: 8_000,
                  ideas: [.wide, .fine]),
            Shape(name: "full-observatory", layers: 4, prelocked: 1, mostLocked: 1, sides: 9...12, periods: 3...6,
                  targets: 2...8, mostAllowance: 4, mostForbidden: 6, moves: 6...6, slack: 2, attempts: 10_000,
                  ideas: [.quartet, .cluster]),
        ]
        #expect(manifest.shapes.count == shapes.count)
        for band in 0..<min(shapes.count, manifest.shapes.count) {
            #expect(manifest.shapes[band] == shapes[band], "band index \(band)")
        }
        let ideas: [Idea] = [.turn, .slide, .trio, .veil, .lock, .stray, .wide, .fine, .quartet, .cluster]
        let searches: [Int] = [20, 19, 0, 6, 4, 7, 263, 0, 6, 7]
        let notes: [String] = [
            "Turn a lattice until its lines cross on every marked star.",
            "Slide a lattice: its lines shift sideways without turning.",
            "Three lattices now: a star shines only where all three cross.",
            "A veiled point must stay dark: no star may shine there.",
            "A locked lattice never moves: tune the others around it.",
            "A few stray stars may shine, up to the allowance shown.",
            "The sky is wider now: the same rules over more points.",
            "A period of five or six spaces a lattice's lines further apart.",
            "Four lattices: every one must cross on each marked star.",
            "Five or more marked stars: reveal the whole constellation.",
        ]
        #expect(manifest.authored.count == 10)
        for index in 0..<min(10, manifest.authored.count) {
            let recipe: Recipe = Recipe(band: index / 2, position: index % 2, idea: ideas[index], note: notes[index],
                                        search: searches[index])
            #expect(manifest.authored[index] == recipe, "recipe \(index)")
        }
        #expect(Self.manifestError() == nil)
    }

    @Test func constantsAndIdeaBandsEqualTheContract() {
        #expect(Self.ints(Manifest.bandCount, Manifest.perBand, Manifest.authoredPerBand) == [5, 20, 2])
        #expect(Self.ints(Manifest.maxNoteLength, Manifest.maxIDLength) == [80, 64])
        #expect(Manifest.keyID == "mo-key")
        #expect(Manifest.keyBudget == 40)
        #expect(Self.ints(Compiler.maxRepairs, Compiler.startTries, Compiler.halfWidth) == [16, 32, 1])
        #expect(Compiler.mostVeils == 2)
        #expect(Compiler.workBudget == 40_000)
        let names: [String] = ["turn", "slide", "trio", "veil", "lock", "stray", "wide", "fine", "quartet", "cluster"]
        #expect(Idea.allCases.map(\.rawValue) == names)
        for index in 0..<min(10, Idea.allCases.count) {
            #expect(Idea.allCases[index].band == index / 2, "\(names[index])")
        }
    }

    @Test func manifestFieldsAreRefused() {
        let shapes: [Shape] = Manifest.standard.shapes
        let recipes: [Recipe] = Manifest.standard.authored
        for id in ["", String(repeating: "a", count: 65), "Moire", "moire observatory", "moire_observatory"] {
            #expect(Self.manifestError(id: id) == .manifest("id"), "id \(id)")
        }
        #expect(Self.manifestError(id: String(repeating: "a", count: 64)) == nil)
        #expect(Self.manifestError(shapes: Array(shapes.dropLast())) == .manifest("shapes"))
        #expect(Self.manifestError(shapes: shapes + [shapes[4]]) == .manifest("shapes"))
        #expect(Self.manifestError(authored: Array(recipes.dropLast())) == .manifest("authored"))
        #expect(Self.manifestError(authored: recipes + [recipes[9]]) == .manifest("authored"))
    }

    @Test func shapeFieldsAreRefusedByName() {
        let shapes: [Shape] = Manifest.standard.shapes
        let long: String = String(repeating: "n", count: 33)
        var cases: [(band: Int, reason: String, shape: Shape)] = []
        for name in ["", long] { cases.append((0, "name", Model.shape(shapes[0], name: name))) }
        for layers in [1, 5] { cases.append((0, "layers", Model.shape(shapes[0], layers: layers))) }
        cases.append((4, "prelocked", Model.shape(shapes[4], prelocked: 0)))
        cases.append((0, "prelocked", Model.shape(shapes[0], prelocked: -1)))
        cases.append((2, "prelocked", Model.shape(shapes[2], prelocked: 3)))
        cases.append((2, "mostLocked", Model.shape(shapes[2], mostLocked: 0)))
        cases.append((3, "mostLocked", Model.shape(shapes[3], mostLocked: 3)))
        for sides in [3...6, 9...13] { cases.append((3, "sides", Model.shape(shapes[3], sides: sides))) }
        for periods in [2...4, 3...7] { cases.append((1, "periods", Model.shape(shapes[1], periods: periods))) }
        for targets in [0...4, 1...9] { cases.append((1, "targets", Model.shape(shapes[1], targets: targets))) }
        for most in [-1, 9] {
            cases.append((2, "mostAllowance", Model.shape(shapes[2], mostAllowance: most)))
            cases.append((2, "mostForbidden", Model.shape(shapes[2], mostForbidden: most)))
        }
        for moves in [0...2, 38...41] { cases.append((0, "moves", Model.shape(shapes[0], moves: moves))) }
        for slack in [-1, 11] { cases.append((0, "slack", Model.shape(shapes[0], slack: slack))) }
        cases.append((0, "slack", Model.shape(shapes[0], moves: 1...31, slack: 10)))
        for attempts in [0, 10_001] { cases.append((4, "attempts", Model.shape(shapes[4], attempts: attempts))) }
        cases.append((3, "ideas", Model.shape(shapes[3], ideas: [])))
        for item in cases {
            var changed: [Shape] = shapes
            changed[item.band] = item.shape
            let error: Failure? = Self.manifestError(shapes: changed)
            #expect(error == .shape(band: item.band, reason: item.reason), "\(item.reason): \(item.shape)")
            #expect(error?.reasonCode == "r3-g22.curriculum")
        }
    }

    @Test func boundaryShapesAreAccepted() {
        let base: Shape = Manifest.standard.shapes[4]
        let accepted: [Shape] = [
            Model.shape(base, name: String(repeating: "n", count: 32), mostLocked: 3, sides: 4...12, targets: 1...8,
                        mostAllowance: 8, mostForbidden: 8, moves: 1...30, slack: 10, attempts: 1),
            Model.shape(base, name: "n", prelocked: 3, mostLocked: 3, sides: 4...4, periods: 6...6, targets: 8...8,
                        mostAllowance: 0, mostForbidden: 0, moves: 40...40, slack: 0, ideas: [.turn]),
        ]
        for shape in accepted {
            var shapes: [Shape] = Manifest.standard.shapes
            shapes[4] = shape
            #expect(Self.manifestError(shapes: shapes) == nil, "\(shape)")
        }
    }

    @Test func recipeFieldsAreRefusedByName() {
        let standard: [Recipe] = Manifest.standard.authored
        let long: String = String(repeating: "x", count: 81)
        let full: String = String(repeating: "x", count: 80)
        let good: Recipe = standard[3]
        var cases: [(reason: String?, recipe: Recipe)] = []
        for band in [0, 2] {
            cases.append(("band", Recipe(band: band, position: 1, idea: good.idea, note: good.note, search: 6)))
        }
        for position in [0, 2] {
            cases.append(("position", Recipe(band: 1, position: position, idea: good.idea, note: good.note,
                                             search: 6)))
        }
        for note in ["", long] {
            cases.append(("note", Recipe(band: 1, position: 1, idea: good.idea, note: note, search: 6)))
        }
        for search in [-1, 10_000] {
            cases.append(("search", Recipe(band: 1, position: 1, idea: good.idea, note: good.note, search: search)))
        }
        cases.append((nil, Recipe(band: 1, position: 1, idea: good.idea, note: full, search: 9_999)))
        cases.append((nil, Recipe(band: 1, position: 1, idea: good.idea, note: "x", search: 0)))
        for item in cases {
            var recipes: [Recipe] = standard
            recipes[3] = item.recipe
            let expected: Failure? = item.reason.map { (reason: String) -> Failure in
                .recipe(index: 3, reason: reason)
            }
            let error: Failure? = Self.manifestError(authored: recipes)
            #expect(error == expected, "\(item.reason ?? "valid"): \(item.recipe)")
            if let error { #expect(error.reasonCode == "r3-g22.curriculum") }
        }
    }

    @Test func theFirstBadFieldIsReported() {
        let shapes: [Shape] = Manifest.standard.shapes
        let recipes: [Recipe] = Manifest.standard.authored
        let fewShapes: [Shape] = Array(shapes.dropLast())
        let fewRecipes: [Recipe] = Array(recipes.dropLast())
        var badShapes: [Shape] = shapes
        badShapes[1] = Model.shape(shapes[1], sides: 3...7, attempts: 0)
        badShapes[3] = Model.shape(shapes[3], name: "")
        var badRecipes: [Recipe] = recipes
        badRecipes[2] = Recipe(band: 1, position: 1, idea: .trio, note: "", search: -1)
        badRecipes[7] = Recipe(band: 0, position: 1, idea: .fine, note: "x", search: 0)
        #expect(Self.manifestError(id: "", shapes: fewShapes, authored: fewRecipes) == .manifest("id"))
        #expect(Self.manifestError(shapes: fewShapes, authored: fewRecipes) == .manifest("shapes"))
        #expect(Self.manifestError(shapes: badShapes, authored: fewRecipes) == .manifest("authored"))
        #expect(Self.manifestError(shapes: badShapes, authored: badRecipes) == .shape(band: 1, reason: "sides"))
        #expect(Self.manifestError(authored: badRecipes) == .recipe(index: 2, reason: "position"))
    }

    // MARK: Draft (T-R03G2203-010)

    @Test func unaliasedRotationsEqualPlainLitSets() {
        let pools: [Int: [Int]] = [3: [0, 4], 4: [0, 2, 4, 6], 5: [0, 2, 4, 6], 6: [0, 1, 2, 3, 4, 5, 6, 7]]
        for period in 3...6 {
            let pool: [Int] = Compiler.unaliasedRotations(period: period)
            #expect(pool == pools[period], "period \(period)")
            for width in 4...12 {
                for height in 4...12 {
                    #expect(Model.plainPool(width: width, height: height, period: period) == pool,
                            "period \(period) on \(width) × \(height)")
                }
            }
        }
    }

    @Test(arguments: 0..<5) func firstDraftsEqualTheModel(band: Int) throws {
        let model: MoireFirstDraft = Self.firstDrafts[band]
        let shape: Shape = Manifest.standard.shapes[band]
        #expect(SeedDerivation.derive(Manifest.standard.seed, index: UInt64(20 * band + 2)) == model.levelSeed)
        let seed: UInt64 = SeedDerivation.derive(model.levelSeed, index: 0)
        var random: SeededRandom = SeededRandom(seed: seed)
        let drafted: Result<Compiler.Draft, CurriculumRejection> = Compiler.draft(shape, random: &random)
        #expect(random == Model.advanced(seed, draws: model.draftDraws), "draft draws")
        if model.periods.isEmpty {
            #expect(Model.outcome(drafted) == model.verdict)
        } else {
            let draft: Compiler.Draft = try drafted.get()
            #expect(Self.ints(draft.width, draft.height) == [model.width, model.height])
            #expect(draft.periods == model.periods)
            #expect(draft.locked == model.locked)
            #expect(draft.hidden.line == model.line)
            #expect(Self.ints(draft.anchor.x, draft.anchor.y) == model.anchor)
            #expect(Self.pairs(draft.targets) == model.targets)
            #expect(Self.pairs(draft.forbidden) == model.forbidden)
            #expect(draft.allowance == model.allowance)
        }
        var whole: SeededRandom = SeededRandom(seed: seed)
        let made: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(shape, band: band, random: &whole, seen: [])
        #expect(Model.outcome(made) == model.verdict)
        #expect(whole == Model.advanced(seed, draws: model.attemptDraws), "attempt draws")
        if case .success(let found) = made { #expect(found.value.witness.moveCount == 1) }
    }

    @Test(arguments: 0..<5) func draftsFollowTheDrawOrder(band: Int) {
        let shape: Shape = Manifest.standard.shapes[band]
        var drafted: Int = 0
        for attempt in 0..<100 {
            let seed: UInt64 = Model.probeSeed(band: band, attempt: attempt)
            var random: SeededRandom = SeededRandom(seed: seed)
            var plainRandom: SeededRandom = SeededRandom(seed: seed)
            let plain: (draft: MoirePlainDraft, reason: String?) = Model.draft(shape, random: &plainRandom)
            let sky: MoirePlainDraft = plain.draft
            switch Compiler.draft(shape, random: &random) {
            case .failure(let rejection):
                #expect(rejection.reason == plain.reason, "attempt \(attempt)")
            case .success(let draft):
                drafted += 1
                #expect(plain.reason == nil, "attempt \(attempt)")
                #expect(Self.ints(draft.width, draft.height) == [sky.width, sky.height], "attempt \(attempt)")
                #expect(draft.periods == sky.periods, "attempt \(attempt)")
                #expect(draft.locked == sky.locked, "attempt \(attempt)")
                #expect(draft.hidden.rotations == sky.rotations, "attempt \(attempt)")
                #expect(draft.hidden.offsets == sky.offsets, "attempt \(attempt)")
                #expect(draft.anchor == sky.anchor, "attempt \(attempt)")
                #expect(sky.stars.contains(draft.anchor), "attempt \(attempt): the anchor is not lit by every layer")
                #expect(draft.targets == sky.targets, "attempt \(attempt)")
                #expect(draft.forbidden == sky.forbidden, "attempt \(attempt)")
                #expect(draft.allowance == sky.stars.count - draft.targets.count, "attempt \(attempt)")
                #expect(draft.forbidden.count <= min(2, shape.mostForbidden), "attempt \(attempt)")
                for point in draft.forbidden {
                    #expect(!sky.stars.contains(point), "attempt \(attempt): a veil on a star")
                }
            }
            #expect(random == plainRandom, "attempt \(attempt): another number of draws")
        }
        #expect(drafted > 0)
    }

    @Test func oneValuedRangesStillDraw() {
        let shape: Shape = Model.shape(Manifest.standard.shapes[0], sides: 6...6, periods: 4...4, targets: 1...8,
                                       mostAllowance: 0, mostForbidden: 0)
        var drafted: Int = 0
        for attempt in 0..<40 {
            let seed: UInt64 = Model.probeSeed(band: 0, attempt: attempt)
            var random: SeededRandom = SeededRandom(seed: seed)
            var draws: Int = 2 + 2 + 1 + 2 + 2
            if case .success(let draft) = Compiler.draft(shape, random: &random) {
                drafted += 1
                draws += 1 + draft.targets.count + 1
            }
            #expect(random == Model.advanced(seed, draws: draws), "attempt \(attempt)")
        }
        #expect(drafted > 0)
    }

    // MARK: Repair and start (T-R03G2203-011)

    @Test(arguments: 0..<5) func revealingEqualsTheSolverCertificate(band: Int) throws {
        let list: [(attempt: Int, draft: Compiler.Draft, random: SeededRandom)] = Model.drafts(band: band,
                                                                                              attempts: 50)
        #expect(!list.isEmpty)
        for item in list {
            let carrier: Level = try Model.carrier(item.draft)
            let solved: MoireSolverResult = try MoireObservatorySolver.solve(carrier)
            guard case .solved(let witness) = solved else {
                Issue.record("attempt \(item.attempt): the carrier is not solved")
                continue
            }
            let certificate: ProductRefutation = try #require(witness.certificate)
            var expected: [MoireSetting] = []
            for values in certificate.solutions {
                expected.append(try #require(MoireObservatorySky.setting(carrier, values: values)))
            }
            let found: [MoireSetting] = Compiler.revealing(item.draft)
            #expect(found == expected, "attempt \(item.attempt)")
            #expect(found.contains(item.draft.hidden), "attempt \(item.attempt): the hidden setting is missing")
            #expect(Compiler.revealing(carrier) == expected, "attempt \(item.attempt): the public form")
        }
    }

    @Test func aDraftOfALevelReadsItsStartAndFirstTarget() throws {
        let level: Level = try Fixtures.quad()
        let draft: Compiler.Draft = Compiler.Draft(level)
        #expect(Self.ints(draft.width, draft.height, draft.allowance) == [10, 9, 2])
        #expect(draft.periods == level.periods)
        #expect(draft.locked == [0, 2])
        #expect(draft.hidden == level.startSetting)
        #expect(draft.anchor == MoirePoint(x: 4, y: 0))
        #expect(draft.targets == level.targets)
        #expect(draft.forbidden == level.forbidden)
        var expected: [MoireSetting] = []
        for setting in IndependentSky.allSettings(level)
        where IndependentSky.judgement(level, setting).hasPrefix("solved:") { expected.append(setting) }
        #expect(expected.count == 2)
        #expect(Compiler.revealing(level) == expected)
    }

    @Test(arguments: MoireObservatoryCompilerTests.repairRows)
    func repairStepsEqualTheModel(row: MoireRepairRow) throws {
        let source: (shape: Shape, band: Int) = Model.repairShape(row.shape)
        var random: SeededRandom = SeededRandom(seed: Model.probeSeed(band: source.band, attempt: row.attempt))
        let drafted: Compiler.Draft = try Compiler.draft(source.shape, random: &random).get()
        var current: Compiler.Draft = drafted
        var settings: [MoireSetting] = Compiler.revealing(current)
        #expect(settings.count == row.revealing)
        var steps: [String] = []
        while settings.count > 1 && steps.count <= 16 {
            var rival: MoireSetting? = nil
            for setting in settings where rival == nil && setting != current.hidden { rival = setting }
            let competitor: [Int] = Model.vector(current, try #require(rival))
            guard let next = Compiler.repair(current, competitor: competitor, shape: source.shape) else { break }
            settings = Compiler.revealing(next)
            let targets: Set<MoirePoint> = Set(next.targets).subtracting(current.targets)
            let veils: Set<MoirePoint> = Set(next.forbidden).subtracting(current.forbidden)
            let locks: Set<Int> = Set(next.locked).subtracting(current.locked)
            #expect(targets.count + veils.count + locks.count == 1, "one change per round")
            #expect(next.allowance == current.allowance - targets.count)
            #expect(next.hidden == current.hidden)
            #expect(next.targets == next.targets.sorted() && next.locked == next.locked.sorted())
            #expect(next.forbidden == next.forbidden.sorted())
            for point in targets { steps.append("t\(point.x).\(point.y)/\(settings.count)") }
            for point in veils { steps.append("f\(point.x).\(point.y)/\(settings.count)") }
            for layer in locks { steps.append("l\(layer)") }
            current = next
        }
        #expect(steps.joined(separator: " ") == row.steps)
        #expect((settings.count == 1) == row.settles)
        let whole: Result<Compiler.Repaired, CurriculumRejection> = Compiler.repaired(drafted, shape: source.shape)
        let rounds: Int = row.steps.split(separator: " ").count
        if row.settles {
            let repaired: Compiler.Repaired = try whole.get()
            #expect(repaired.draft == current)
            #expect(repaired.rounds == rounds)
            let exact: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(drafted, shape: source.shape, maxRounds: rounds)
            #expect(Model.outcome(exact) == "accepted")
            let short: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(drafted, shape: source.shape, maxRounds: rounds - 1)
            #expect(Model.outcome(short) == "ambiguous", "one round fewer")
        } else {
            #expect(Model.outcome(whole) == "ambiguous")
        }
    }

    @Test(arguments: 0..<2) func bandsWithoutSeparatorsAreNeverRepaired(band: Int) {
        let shape: Shape = Manifest.standard.shapes[band]
        var settled: Int = 0
        var refused: Int = 0
        for item in Model.drafts(band: band, attempts: 100) {
            let settings: [MoireSetting] = Compiler.revealing(item.draft)
            let result: Result<Compiler.Repaired, CurriculumRejection> = Compiler.repaired(item.draft, shape: shape)
            if settings.count == 1 {
                settled += 1
                if case .success(let repaired) = result {
                    #expect(repaired.draft == item.draft && repaired.rounds == 0, "attempt \(item.attempt)")
                } else {
                    Issue.record("attempt \(item.attempt): a unique draft was refused")
                }
            } else {
                refused += 1
                #expect(Model.outcome(result) == "ambiguous", "attempt \(item.attempt)")
                for setting in settings.prefix(3) where setting != item.draft.hidden {
                    let next: Compiler.Draft? = Compiler.repair(item.draft,
                                                               competitor: Model.vector(item.draft, setting),
                                                               shape: shape)
                    #expect(next == nil, "attempt \(item.attempt)")
                }
            }
        }
        // MODEL: band 1 accepts 27 and finds 45 ambiguous, band 2 14 and 69; no other reason follows the repair.
        #expect(Self.ints(settled, refused) == (band == 0 ? [27, 45] : [14, 69]))
    }

    @Test(arguments: 0..<5) func startsFollowTheSharedDraw(band: Int) throws {
        let shape: Shape = Manifest.standard.shapes[band]
        var starts: Int = 0
        for item in Model.drafts(band: band, attempts: 100) {
            guard case .success(let repaired) = Compiler.repaired(item.draft, shape: shape) else { continue }
            let draft: Compiler.Draft = repaired.draft
            let free: [Int] = Model.freeLayers(draft)
            let hidden: [Int] = Model.vector(draft, draft.hidden)
            // The start restated: at most 32 tries, one draw of −1 … 1 per dial, the first in the band's moves.
            var plainRandom: SeededRandom = item.random
            var expected: [Int]? = nil
            for _ in 0..<32 where expected == nil {
                var values: [Int] = hidden
                for index in 0..<hidden.count {
                    let size: Int = index % 2 == 0 ? 8 : draft.periods[free[index / 2]]
                    values[index] = IndependentSky.residue(hidden[index] + plainRandom.int(-1...1), size)
                }
                var changed: Int = 0
                for index in 0..<hidden.count where values[index] != hidden[index] { changed += 1 }
                if shape.moves.contains(changed) { expected = values }
            }
            var random: SeededRandom = item.random
            switch Compiler.started(draft, shape: shape, random: &random) {
            case .failure(let rejection):
                #expect(rejection.reason == "outOfBand", "attempt \(item.attempt)")
                #expect(expected == nil, "attempt \(item.attempt)")
            case .success(let start):
                starts += 1
                #expect(Model.vector(draft, start) == expected, "attempt \(item.attempt)")
                #expect(start != draft.hidden, "attempt \(item.attempt)")
                for layer in draft.locked {
                    #expect(start.rotations[layer] == draft.hidden.rotations[layer], "attempt \(item.attempt)")
                    #expect(start.offsets[layer] == draft.hidden.offsets[layer], "attempt \(item.attempt)")
                }
                // The level's own check refuses a start that reveals.
                let level: Level = try Model.level(draft, start: start, id: "mo-key")
                #expect(!IndependentSky.judgement(level, start).hasPrefix("solved:"), "attempt \(item.attempt)")
                #expect(shape.moves.contains(Model.distance(start, draft.hidden)), "attempt \(item.attempt)")
            }
            #expect(random == plainRandom, "attempt \(item.attempt): another number of draws")
        }
        #expect(starts == [27, 14, 12, 9, 3][band], "MODEL: every started draft is accepted")
    }

    @Test func aStartThatNeverFitsIsOutOfBand() throws {
        let shape: Shape = Model.shape(Manifest.standard.shapes[0], moves: 5...6)
        let seed: UInt64 = SeedDerivation.derive(Self.firstDrafts[0].levelSeed, index: 0)
        var random: SeededRandom = SeededRandom(seed: seed)
        let draft: Compiler.Draft = try Compiler.draft(shape, random: &random).get()
        #expect(Model.outcome(Compiler.started(draft, shape: shape, random: &random)) == "outOfBand")
        #expect(random == Model.advanced(seed, draws: 13 + 32 * 4), "32 tries of four dials")
    }

    // MARK: Acceptance, key and duplicates (T-R03G2203-014)

    @Test func theCounterexamplesAreRefused() throws {
        let pair: Level = try Fixtures.pair()
        #expect(pair.fingerprint == "c6386907e6837b7b6fbe946d3dc8f43eb87a18695aab3145088609ac9a79f7e5")
        let first: Result<MoireWitness, CurriculumRejection> =
            Compiler.accept(pair, target: IndependentSky.setting("3/2,1/0"), moves: 1...6, slack: 3)
        #expect(Model.outcome(first) == "ambiguous")

        let locked: Level = try Fixtures.locked()
        let flagged: Level = try Level(id: "r03-g22-cx-flag", width: locked.width, height: locked.height,
                                       periods: locked.periods, rotations: locked.rotations, offsets: locked.offsets,
                                       locked: locked.locked, targetX: locked.targetX, targetY: locked.targetY,
                                       forbiddenX: locked.forbiddenX, forbiddenY: locked.forbiddenY,
                                       allowance: locked.allowance, budget: locked.budget, certifiedImpossible: true)
        #expect(flagged.fingerprint == "ffed223fd1ba7784d01da36211c6aca2b4877708ed4b5ad9e21dc0fdd791c00c")
        let target: MoireSetting = IndependentSky.setting("4/2,5/0,0/1")
        #expect(Model.outcome(Compiler.accept(flagged, target: target, moves: 1...6, slack: 3)) == "unverified")
        #expect(Model.outcome(Compiler.accept(locked, target: target, moves: 1...6, slack: 3)) == "accepted")

        let small: Level = try Fixtures.fxSmall()
        let tight: Level = try Level(id: "r03-g22-fx-b3", width: small.width, height: small.height,
                                     periods: small.periods, rotations: small.rotations, offsets: small.offsets,
                                     locked: small.locked, targetX: small.targetX, targetY: small.targetY,
                                     forbiddenX: small.forbiddenX, forbiddenY: small.forbiddenY,
                                     allowance: small.allowance, budget: 3)
        #expect(tight.fingerprint == "1652acc2d12fa385a2e853f548f66c62292177d5979a2305c4bb8888fb8d671a")
        let answer: MoireSetting = IndependentSky.setting("2/1,0/1,2/1")
        #expect(Model.outcome(Compiler.accept(tight, target: answer, moves: 1...6, slack: -1)) == "unverified")
        let accepted: MoireWitness = try Compiler.accept(tight, target: answer, moves: 1...6, slack: 3).get()
        #expect(accepted.moveCount == 4)
        #expect(accepted.target == answer)
        #expect(accepted.solutionCount == 1)
    }

    @Test func acceptanceReachesItsGuards() throws {
        let small: Level = try Fixtures.fxSmall()
        let answer: MoireSetting = IndependentSky.setting("2/1,0/1,2/1")
        let other: MoireSetting = IndependentSky.setting("2/1,0/1,2/2")
        #expect(Model.outcome(Compiler.accept(small, target: other, moves: 4...4, slack: 3)) == "targetFails")
        #expect(Model.outcome(Compiler.accept(small, target: answer, moves: 1...3, slack: 3)) == "outOfBand")
        #expect(Model.outcome(Compiler.accept(small, target: answer, moves: 4...4, slack: 37)) == "overBudget")
        #expect(Model.outcome(Compiler.accept(small, target: answer, moves: 4...4, slack: 36)) == "accepted")
        let starved: Result<MoireWitness, CurriculumRejection> =
            Compiler.accept(small, target: answer, moves: 4...4, slack: 3, budget: 1)
        #expect(Model.outcome(starved) == "undecided")
        let impossible: Level = try Fixtures.cxParity()
        let none: Result<MoireWitness, CurriculumRejection> =
            Compiler.accept(impossible, target: impossible.startSetting, moves: 1...4, slack: 3)
        #expect(Model.outcome(none) == "unsolvable")
        #expect(Compiler.precheck(small, target: answer, moves: 4...4) == nil)
        #expect(Compiler.precheck(small, target: answer, moves: 1...3)?.reason == "outOfBand")
        #expect(Compiler.precheck(small, target: answer, moves: 5...6)?.reason == "outOfBand")
    }

    @Test(arguments: 0..<5) func authoredRecipesEqualTheModel(band: Int) throws {
        var seen: Set<String> = []
        for index in (2 * band)...(2 * band + 1) {
            let row: MoireAuthoredRow = Self.authoredRows[index]
            let recipe: Recipe = Manifest.standard.authored[index]
            let made: Compiler.Accepted = try Compiler.checkAuthored(recipe, index: index,
                                                                     manifest: Manifest.standard, seen: &seen)
            #expect(made.witness.target.line == row.target, "\(row.id)")
            #expect(Model.text(made.witness.moves) == row.edits, "\(row.id)")
            #expect(made.witness.work == row.work, "\(row.id)")
            #expect(made.repairs == row.repairs, "\(row.id)")
            #expect(made.slack == Manifest.standard.shapes[band].slack, "\(row.id)")
            let budget: Int = made.witness.moveCount + made.slack
            let stored: Level = try #require(Compiler.rebuilt(made.level, id: row.id, budget: budget))
            #expect(stored.fingerprint == row.fingerprint, "\(row.id)")
            #expect(Compiler.geometryKey(stored) == row.key, "\(row.id)")
            let ideas: Set<Idea> = Compiler.ideas(stored, witness: made.witness.moves)
            #expect(Model.text(ideas) == row.ideas, "\(row.id)")
            #expect(ideas.contains(recipe.idea), "\(row.id)")
            #expect(seen.contains(row.key), "\(row.id): the key is not in the seen set")
            #expect(seen.contains(try Self.keyed(stored).fingerprint), "\(row.id): the fingerprint is not seen")
        }
    }

    @Test(arguments: [6, 8]) func geometryKeyIgnoresSymmetryAndLayerOrder(index: Int) throws {
        let level: Level = try Self.keyed(try Self.authored(index).level)
        let key: String = Compiler.geometryKey(level)
        #expect(key == Self.authoredRows[index].key)
        for symmetry in GridSymmetry.allCases {
            let copy: Level = try Model.image(level, symmetry)
            #expect(Compiler.geometryKey(copy) == key, "\(symmetry)")
            let targets: [MoirePoint] = Model.images(level.targets, of: level, symmetry)
            let forbidden: [MoirePoint] = Model.images(level.forbidden, of: level, symmetry)
            var layers: [[Int]] = []
            for layer in 0..<level.periods.count {
                if level.locked.contains(layer) {
                    let found: (rotation: Int, offset: Int)? =
                        Model.imageDial(level, layer: layer, rotation: level.rotations[layer],
                                        offset: level.offsets[layer], symmetry)
                    let dial: (rotation: Int, offset: Int) = try #require(found)
                    let made: (rotation: Int, offset: Int) = Compiler.imageDial(level, layer: layer, under: symmetry)
                    #expect(made.rotation == dial.rotation && made.offset == dial.offset, "\(symmetry)")
                    layers.append([level.periods[layer], 1, dial.rotation, dial.offset])
                } else {
                    layers.append([level.periods[layer], 0, 0, 0])
                }
            }
            layers.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
            let image: Compiler.KeyImage = Compiler.keyImage(level, under: symmetry)
            #expect(Self.ints(image.width, image.height) == [copy.width, copy.height], "\(symmetry)")
            #expect(image.targetX == targets.map(\.x) && image.targetY == targets.map(\.y), "\(symmetry)")
            #expect(image.forbiddenX == forbidden.map(\.x) && image.forbiddenY == forbidden.map(\.y), "\(symmetry)")
            #expect(image.layers == layers, "\(symmetry)")
            #expect(image.allowance == level.allowance, "\(symmetry)")
        }
        let count: Int = level.periods.count
        var orders: [[Int]] = [Array((0..<count).reversed())]
        orders.append(Array(1..<count) + [0])
        for order in orders {
            let copy: Level = try Model.relabeled(level, order: order)
            #expect(copy.fingerprint != level.fingerprint)
            #expect(Compiler.geometryKey(copy) == key, "layer order \(order)")
        }
    }

    @Test func geometryKeyReadsTheSkyAndNotTheStart() throws {
        let level: Level = try Fixtures.fxSmall()
        let key: String = Compiler.geometryKey(level)
        let moved: Level = try #require(Fixtures.variant(level, start: IndependentSky.setting("2/1,6/2,5/1")))
        #expect(Compiler.geometryKey(moved) == key, "a free layer's start dial is no part of the key")
        #expect(Compiler.geometryKey(try Self.keyed(level)) == key, "id and budget are no part of the key")
        let changed: [Level?] = [
            Fixtures.variant(level, allowance: 1),
            Fixtures.variant(level, forbidden: []),
            Fixtures.variant(level, targets: [MoirePoint(x: 5, y: 2)]),
            Fixtures.variant(level, start: IndependentSky.setting("2/0,7/0,5/3")),
        ]
        for copy in changed {
            #expect(Compiler.geometryKey(try #require(copy)) != key)
        }
    }

    @Test(arguments: [GridSymmetry.mirrorColumns, .transpose])
    func copiesOfTheWideLevelAreRefused(symmetry: GridSymmetry) throws {
        let made: Compiler.Accepted = try Self.authored(6)
        let level: Level = try Self.keyed(made.level)
        let copy: Level = try Model.image(level, symmetry)
        let target: MoireSetting = try Model.image(level, made.witness.target, symmetry)
        let seen: Set<String> = [Compiler.geometryKey(level), level.fingerprint]
        #expect(copy.fingerprint != level.fingerprint)
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(level))
        let shapes: [Shape] = Manifest.standard.shapes
        let runs: [(shape: Int, band: Int, seen: Set<String>, expected: String)] = [
            (3, 3, seen, "duplicate"), (3, 2, seen, "untaught"), (3, 2, [], "untaught"), (3, 3, [], "accepted"),
            (2, 2, [], "outOfBand"),
        ]
        for run in runs {
            let result: Result<MoireWitness, CurriculumRejection> =
                Compiler.finish(copy, target: target, shape: shapes[run.shape], band: run.band, seen: run.seen)
            #expect(Model.outcome(result) == run.expected, "shape \(run.shape) band \(run.band)")
        }
    }

    @Test func aRepeatedKeyOrFingerprintAloneIsADuplicate() throws {
        let made: Compiler.Accepted = try Self.authored(6)
        let level: Level = try Self.keyed(made.level)
        let runs: [(seen: Set<String>, expected: String)] = [
            ([level.fingerprint], "duplicate"), ([Compiler.geometryKey(level)], "duplicate"), ([], "accepted"),
        ]
        for run in runs {
            let result: Result<MoireWitness, CurriculumRejection> =
                Compiler.finish(level, target: made.witness.target, shape: Manifest.standard.shapes[3], band: 3,
                                seen: run.seen)
            #expect(Model.outcome(result) == run.expected)
        }
    }

    @Test func ideasReadTheLevelAndItsWitness() throws {
        let turn: MoireDialEdit = MoireDialEdit(layer: 1, dial: .rotation, value: 1)
        let slide: MoireDialEdit = MoireDialEdit(layer: 1, dial: .offset, value: 0)
        #expect(Model.text(Compiler.ideas(try Fixtures.tight(), witness: [])) == "lock+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.tight(), witness: [turn])) == "lock+turn+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.tight(), witness: [slide])) == "lock+slide+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.pair(), witness: [])) == "lock+stray+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.cxForbidden(), witness: [])) == "lock+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.fxSmall(), witness: [])) == "lock+stray+trio+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.locked(), witness: [])) == "fine+lock+stray+trio+veil")
        #expect(Model.text(Compiler.ideas(try Fixtures.wide(), witness: []))
                == "fine+quartet+stray+trio+veil+wide")
        // Four targets are no cluster, five are; a side of 9 is wide, the 8 × 7 sky above is not.
        var targets: [MoirePoint] = [MoirePoint(x: 0, y: 0), MoirePoint(x: 1, y: 0), MoirePoint(x: 2, y: 0),
                                     MoirePoint(x: 3, y: 0)]
        let four: Level = try #require(Fixtures.variant(try Fixtures.trio(), targets: targets))
        targets.append(MoirePoint(x: 4, y: 0))
        let five: Level = try #require(Fixtures.variant(try Fixtures.trio(), targets: targets))
        #expect(Model.text(Compiler.ideas(four, witness: [])) == "fine+lock+stray+trio+veil+wide")
        #expect(Model.text(Compiler.ideas(five, witness: [])) == "cluster+fine+lock+stray+trio+veil+wide")
    }

    // MARK: Compile refusals (T-R03G2203-016)

    @Test(arguments: [(3, "idea"), (0, "strays")])
    func aRefusedRecipeStopsTheCompile(search: Int, reason: String) throws {
        let manifest: Manifest = try Self.manifest(firstSearch: search)
        let expected: Failure = .recipe(index: 0, reason: reason)
        #expect(Self.compileError(manifest) == expected)
        #expect(Self.bandError(manifest) == expected)
        let checked: Failure? = Self.refusal { () throws(Failure) -> Void in
            var seen: Set<String> = []
            _ = try Compiler.checkAuthored(manifest.authored[0], index: 0, manifest: manifest, seen: &seen)
        }
        #expect(checked == expected)
        #expect(expected.reasonCode == "r3-g22.curriculum")
    }

    @Test func anUnfillableBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [Shape] = standard.shapes
        shapes[0] = Model.shape(shapes[0], attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let expected: Failure = .exhausted(band: 0, level: 3, rejections: ["strays": 1])
        var reported: [Int] = []
        let error: Failure? = Self.refusal { () throws(Failure) -> Void in
            _ = try Compiler.compile(manifest, onBand: { (band: Int, _: [String: Int]) -> Void in
                reported.append(band)
            })
        }
        #expect(error == expected)
        #expect(error?.reasonCode == "r3-g22.curriculum")
        #expect(reported.isEmpty, "a band that cannot be filled was reported")
        #expect(Self.compileError(manifest) == expected)
        #expect(Self.bandError(manifest) == expected)
    }

    @Test func slotsOutsideTheBandAreRefused() throws {
        let manifest: Manifest = Manifest.standard
        for band in [-1, 5] {
            let error: Failure? = Self.refusal { () throws(Failure) -> Void in
                _ = try Compiler.compileSlot(manifest, band: band, slot: 2, seen: [])
            }
            #expect(error == .shape(band: band, reason: "band"))
        }
        for slot in [-1, 0, 1, 20] {
            let error: Failure? = Self.refusal { () throws(Failure) -> Void in
                _ = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: [])
            }
            #expect(error == .shape(band: 0, reason: "position"), "slot \(slot)")
        }
        // MODEL: the standard seed fills slot 2 of band index 0 at attempt 0.
        let entry: MoireObservatoryCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: 2, seen: [])
        #expect(Self.ints(entry.slot, entry.attempt, entry.moveCount) == [2, 0, 1])
        #expect(entry.target.line == "6/2,0/0")
        #expect(try Self.keyed(entry.level).fingerprint
                == "5e06b152cc2ea6fe6360104d929873da9eed7eca686854bcdfd11abbaa84c02f")
    }
}
