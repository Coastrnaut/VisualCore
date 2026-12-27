// AuroraGeodeCompilerTests — feature R03-G23-03 T-R03G2303-007, 011, 024 and 029 (agent B) (FR-R03G2303-004 … 010,
// 012; SC-R03G2303-003, 007; contracts/compiler.md, contracts/placement-counter.md; edge cases E1 … E8). The level
// compiler of Aurora Geode, stage by stage:
// - T-007: the carrier over every cut set, the five first drafts with their draw counts, the fan of every source value
//   (read through the counter, because the contract names no fan function), the placement counter against the solver
//   and against a plain count, its refusal of three free sources, the lock repair and the walked start;
// - T-011: counterexamples 3a, 3b and 3c, the placement rule on the committed fixtures, the acceptance, the symmetry
//   images, both keys, the lower bound, the ideas and their bands;
// - T-024: ag-062 and its copies through `finish`, the third level of one goal, and the refusals `repeatGoal` and
//   `duplicate` the real compile makes in the band indices 0 and 1;
// - T-029: the unfillable band, two refused recipes, bands and slots outside their range.
//
// Bands are 0-based here ("band index"). Expected values marked MODEL come from the lead's independent Python model
// (private scripts g2303, catalog digest 264830f1…), or from the literals of spec §Authored levels. Everything else is
// restated by plain code of this file: `GeodeSymmetryModel` maps points by formulas and compass values by arithmetic,
// without `CellGrid`, `GridSymmetry` images or the compiler; auroras come from `AuroraGeodeReference`. No key text is
// compared with a model value. Draws are counted by comparing the generator with a second one of the same seed after
// that many `next()` calls. No clock, no system random source, no stored catalog.
//
// Declared here for this file only: `GeodeCompilerFixtures`, `GeodeAuthoredLiteral`, `GeodeFirstDraft`,
// `GeodeSymmetryModel`, `GeodeSolverPart` and `GeodeBandFigures`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// One authored level of spec §Authored levels (or one catalog level of the model), as literals.
struct GeodeAuthoredLiteral: Sendable {
    /// The catalog id.
    let id: String
    /// Width and height.
    let size: [Int]
    /// The cuts NE, NW, SW, SE.
    let cuts: [Int]
    /// The start line.
    let start: String
    /// The locked sources, ascending.
    let locked: [Int]
    /// The targets E … SE.
    let targets: [Int]
    /// The witness target line.
    let target: String
    /// The witness edits, "s0 turn 4,s0 step 2".
    let edits: String
    /// The ideas the level uses.
    let ideas: Set<AuroraGeodeIdea>

    /// The checked level with id `id` and budget `budget`.
    func level(id: String = "ag-key", budget: Int = 40) throws(AuroraGeodeError) -> AuroraGeodeLevel {
        try GeodeCompilerFixtures.level(id: id, size: size, cuts: cuts, start: start, locked: locked, targets: targets,
                                        budget: budget)
    }

    /// The witness target as a setting.
    var hidden: AuroraGeodeSetting { AuroraGeodeFixtures.setting(target) }
}

/// The first draft of a band (contracts/compiler.md §Fixtures; MODEL).
struct GeodeFirstDraft: Sendable, CustomTestStringConvertible {
    /// The band index.
    let band: Int
    /// The seed of slot 2, attempt 0.
    let seed: UInt64
    /// Width and height.
    let size: [Int]
    /// The cuts NE, NW, SW, SE.
    let cuts: [Int]
    /// The hidden setting's line.
    let hidden: String
    /// The sources locked before the repair.
    let prelocked: [Int]
    /// The hidden setting's aurora.
    let targets: [Int]
    /// The draws of the draft alone.
    let draftDraws: Int
    /// The draws of the whole attempt.
    let draws: Int
    /// The placements counted for the pre-locks alone.
    let placements: Int
    /// Why the attempt is refused.
    let reason: String

    var testDescription: String { "band index \(band)" }
}

/// The parts of `counterEqualsTheSolver`.
enum GeodeSolverPart: String, Sendable, CaseIterable {
    /// The 24 small levels of R03-G23-02.
    case small
    /// The first 20 accepted probe drafts of band index 0.
    case band0
    /// The first 20 accepted probe drafts of band index 1.
    case band1
    /// The first 5 of the first 20 accepted probe drafts of band index 2 (three parts, for the 10 s of a case).
    case band2First
    /// The next 5 of them.
    case band2Second
    /// The last 10 of them.
    case band2Third
}

/// What the compile of one band reports (MODEL), and the refusals of §Fixtures inside it.
struct GeodeBandFigures: Sendable, CustomTestStringConvertible {
    /// The band index.
    let band: Int
    /// The attempts of slots 2 … 19.
    let attempts: Int
    /// The solver runs, the authored checks included.
    let solves: Int
    /// The solver work of those runs.
    let work: Int
    /// The search indices of the two authored levels.
    let searches: [Int]
    /// The rejections by reason.
    let rejections: [String: Int]
    /// The refused attempts of §Fixtures as [slot, attempt].
    let refused: [[Int]]
    /// Their reason.
    let reason: String

    var testDescription: String { "band index \(band)" }
}

/// The eight lattice symmetries by plain formulas: points by coordinates, compass values by arithmetic mod 8.
enum GeodeSymmetryModel {
    /// Every symmetry.
    static let all: [GridSymmetry] = [.identity, .quarterTurn, .halfTurn, .threeQuarterTurn, .mirrorRows,
                                      .mirrorColumns, .transpose, .antiTranspose]

    /// Whether the symmetry exchanges width and height.
    static func swaps(_ symmetry: GridSymmetry) -> Bool {
        switch symmetry {
        case .quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose: return true
        default: return false
        }
    }

    /// Whether the symmetry is a reflection, which reverses the order of the three bands.
    static func reflects(_ symmetry: GridSymmetry) -> Bool {
        switch symmetry {
        case .mirrorRows, .mirrorColumns, .transpose, .antiTranspose: return true
        default: return false
        }
    }

    /// The image of the point (`x`, `y`) of a `width` × `height` crystal.
    static func point(_ symmetry: GridSymmetry, width: Int, height: Int, x: Int, y: Int) -> (x: Int, y: Int) {
        switch symmetry {
        case .identity: return (x: x, y: y)
        case .quarterTurn: return (x: height - y, y: x)
        case .halfTurn: return (x: width - x, y: height - y)
        case .threeQuarterTurn: return (x: y, y: width - x)
        case .mirrorRows: return (x: x, y: height - y)
        case .mirrorColumns: return (x: width - x, y: y)
        case .transpose: return (x: y, y: x)
        case .antiTranspose: return (x: height - y, y: width - x)
        }
    }

    /// The image of a compass direction: a turn adds, a reflection subtracts from its axis.
    static func compass(_ symmetry: GridSymmetry, _ direction: Int) -> Int {
        switch symmetry {
        case .identity: return direction
        case .quarterTurn: return (direction + 2) % 8
        case .halfTurn: return (direction + 4) % 8
        case .threeQuarterTurn: return (direction + 6) % 8
        case .mirrorRows: return (8 - direction) % 8
        case .mirrorColumns: return (12 - direction) % 8
        case .transpose: return (10 - direction) % 8
        case .antiTranspose: return (14 - direction) % 8
        }
    }

    /// The image of a setting of `level`, new source i being old source `relabeling[i]`.
    static func setting(_ setting: AuroraGeodeSetting, of level: AuroraGeodeLevel, under symmetry: GridSymmetry,
                        relabeling: [Int]) -> AuroraGeodeSetting {
        var sources: [AuroraGeodeSource] = []
        for old in relabeling {
            let source: AuroraGeodeSource = setting.sources[old]
            let moved: (x: Int, y: Int) = point(symmetry, width: level.width, height: level.height, x: source.x,
                                                y: source.y)
            sources.append(AuroraGeodeSource(x: moved.x, y: moved.y, aim: compass(symmetry, source.aim)))
        }
        return AuroraGeodeSetting(sources: sources)
    }

    /// The image of `level` with id "ag-key" and budget 40, new source i being old source `relabeling[i]`.
    static func image(_ level: AuroraGeodeLevel, under symmetry: GridSymmetry,
                      relabeling: [Int]) throws(AuroraGeodeError) -> AuroraGeodeLevel {
        var cuts: [Int] = [0, 0, 0, 0]
        for corner in 0..<4 { cuts[(compass(symmetry, 2 * corner + 1) - 1) / 2] = level.cuts[corner] }
        var targets: [Int] = [0, 0, 0, 0, 0, 0, 0, 0]
        for facet in 0..<8 {
            let mask: Int = level.targets[facet]
            let low: Int = mask & 1
            let high: Int = (mask >> 2) & 1
            let reversed: Int = (low << 2) | (mask & 2) | high
            targets[compass(symmetry, facet)] = reflects(symmetry) ? reversed : mask
        }
        var locked: [Int] = []
        for new in 0..<relabeling.count where level.locked.contains(relabeling[new]) { locked.append(new) }
        let start: AuroraGeodeSetting = setting(level.startSetting, of: level, under: symmetry, relabeling: relabeling)
        let size: [Int] = swaps(symmetry) ? [level.height, level.width] : [level.width, level.height]
        return try GeodeCompilerFixtures.level(id: "ag-key", size: size, cuts: cuts, start: start.line, locked: locked,
                                               targets: targets, budget: 40)
    }
}

/// The compiler-test fixtures (see the file header).
enum GeodeCompilerFixtures {
    typealias Compiler = AuroraGeodeCompiler
    typealias Level = AuroraGeodeLevel
    typealias Manifest = AuroraGeodeCurriculumManifest

    /// The standard manifest's seed (spec §Input; a literal, not read from the manifest).
    static let seed: UInt64 = 0x0000_c05b_e896_f1c7

    /// The targets of a shell level: band 0 on the east facet alone.
    static let shellTargets: [Int] = [1, 0, 0, 0, 0, 0, 0, 0]

    /// The checked level of plain values, the start given as a line.
    static func level(id: String, size: [Int], cuts: [Int], start: String, locked: [Int], targets: [Int],
                      budget: Int) throws(AuroraGeodeError) -> Level {
        var xs: [Int] = []
        var ys: [Int] = []
        var aims: [Int] = []
        for source in AuroraGeodeFixtures.setting(start).sources {
            xs.append(source.x)
            ys.append(source.y)
            aims.append(source.aim)
        }
        return try Level(id: id, width: size[0], height: size[1], cuts: cuts, sourceX: xs, sourceY: ys, aims: aims,
                         locked: locked, targets: targets, budget: budget)
    }

    /// The seed of attempt `attempt` of filler slot `slot` of band index `band`.
    static func slotSeed(band: Int, slot: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(SeedDerivation.derive(seed, index: UInt64(20 * band + slot)), index: UInt64(attempt))
    }

    /// The seed of search index `search` of authored recipe `recipe`.
    static func recipeSeed(_ recipe: Int, search: Int) -> UInt64 {
        SeedDerivation.derive(SeedDerivation.derive(seed, index: UInt64(1_000 + recipe)), index: UInt64(search))
    }

    /// The probe seed of attempt `attempt` of band index `band`.
    static func probeSeed(band: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(0x2303 ^ UInt64(band), index: UInt64(attempt))
    }

    /// A generator of `seed` after `draws` calls of `next()`.
    static func advanced(seed: UInt64, draws: Int) -> SeededRandom {
        var random: SeededRandom = SeededRandom(seed: seed)
        for _ in 0..<draws { _ = random.next() }
        return random
    }

    /// The standard shape of band index `band`.
    static func shape(_ band: Int) -> AuroraGeodeBandShape { Manifest.standard.shapes[band] }

    /// One attempt of band index `band` from `seed`, with what it reported; `events` keeps the order.
    static func attempt(band: Int, seed: UInt64, seen: Set<String> = [], goals: [String: Int] = [:])
        -> (result: Compiler.Candidate, events: [Compiler.Event], random: SeededRandom) {
        var random: SeededRandom = SeededRandom(seed: seed)
        var events: [Compiler.Event] = []
        let result: Compiler.Candidate = Compiler.candidate(
            shape(band), band: band, random: &random, seen: seen, goals: goals,
            observe: { (event: Compiler.Event) -> Void in events.append(event) })
        return (result: result, events: events, random: random)
    }

    /// "accepted" or the reason of a refusal.
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The number of solver runs among `events`.
    static func solves(_ events: [Compiler.Event]) -> Int {
        var count: Int = 0
        for event in events {
            if case .solved = event { count += 1 }
        }
        return count
    }

    /// `f`! for 0 … 2 free sources and beyond.
    static func factorial(_ value: Int) -> Int {
        var result: Int = 1
        for factor in 1...max(value, 1) { result *= factor }
        return result
    }

    /// One placement as a text that does not depend on the order of its sources.
    static func placementText(_ sources: [AuroraGeodeSource]) -> String {
        var texts: [String] = []
        for source in sources { texts.append(source.text) }
        return texts.sorted().joined(separator: ",")
    }

    /// The placement of the free sources of `level` in `setting`.
    static func freePlacement(_ level: Level, _ setting: AuroraGeodeSetting) -> String {
        var free: [AuroraGeodeSource] = []
        for index in level.freeSources where index < setting.sources.count { free.append(setting.sources[index]) }
        return placementText(free)
    }

    /// The listed placements of `count` as texts; an index outside the candidates gives "bad index".
    static func texts(_ count: Compiler.PlacementCount) -> [String] {
        var result: [String] = []
        for placement in count.placements {
            var sources: [AuroraGeodeSource] = []
            for index in placement where index >= 0 && index < count.candidates.count {
                sources.append(count.candidates[index])
            }
            result.append(sources.count == placement.count ? placementText(sources) : "bad index")
        }
        return result
    }

    /// The edits of "s0 turn 4,s0 step 2".
    static func edits(_ text: String) -> [AuroraGeodeEdit] {
        var result: [AuroraGeodeEdit] = []
        for part in text.split(separator: ",") {
            let words: [Substring] = part.split(separator: " ")
            guard words.count == 3, let source = Int(words[0].dropFirst()), let direction = Int(words[2]) else {
                continue
            }
            let kind: AuroraGeodeEditKind = words[1] == "turn" ? .turn : .step
            result.append(AuroraGeodeEdit(source: source, kind: kind, direction: direction))
        }
        return result
    }

    // MARK: Tables (MODEL)

    /// The five first drafts of §Fixtures; the draw counts of the draft alone and the placements are the model's.
    static let firstDrafts: [GeodeFirstDraft] = [
        GeodeFirstDraft(band: 0, seed: 0xc541_04b5_f3a0_6667, size: [7, 4], cuts: [0, 0, 0, 0], hidden: "2.1/7",
                        prelocked: [], targets: [4, 0, 0, 0, 0, 0, 3, 0], draftDraws: 10, draws: 10, placements: 15,
                        reason: "ambiguous"),
        GeodeFirstDraft(band: 1, seed: 0xf3fb_a274_a922_8a28, size: [5, 6], cuts: [0, 0, 0, 0], hidden: "4.4/7,3.3/1",
                        prelocked: [], targets: [7, 0, 4, 0, 0, 0, 1, 0], draftDraws: 12, draws: 12, placements: 332,
                        reason: "ambiguous"),
        GeodeFirstDraft(band: 2, seed: 0xaba6_5b6f_1fa2_4cea, size: [7, 7], cuts: [0, 0, 0, 0], hidden: "1.6/3,5.1/0",
                        prelocked: [], targets: [6, 0, 3, 0, 6, 0, 1, 0], draftDraws: 12, draws: 12, placements: 126,
                        reason: "ambiguous"),
        GeodeFirstDraft(band: 3, seed: 0xcff5_3580_033e_d257, size: [5, 5], cuts: [2, 2, 1, 2],
                        hidden: "1.2/7,2.4/3,1.3/4", prelocked: [2], targets: [4, 0, 1, 7, 6, 1, 3, 6], draftDraws: 15,
                        draws: 20, placements: 2, reason: "outOfBand"),
        GeodeFirstDraft(band: 4, seed: 0x0a75_fb86_aae5_e78b, size: [7, 8], cuts: [0, 1, 2, 1],
                        hidden: "5.3/3,4.7/0,4.1/4", prelocked: [0], targets: [3, 0, 5, 2, 5, 2, 4, 0], draftDraws: 15,
                        draws: 15, placements: 215, reason: "ambiguous"),
    ]

    /// ag-062 (recipe 7, search 100): the overlap level with two locked sources.
    static let overlap: GeodeAuthoredLiteral = GeodeAuthoredLiteral(
        id: "ag-062", size: [6, 6], cuts: [1, 2, 2, 1], start: "2.3/4,5.4/2,4.3/4", locked: [0, 2],
        targets: [2, 0, 4, 1, 2, 4, 0, 1], target: "2.3/4,2.4/0,4.3/4",
        edits: "s1 turn 0,s1 step 3,s1 step 4,s1 step 5", ideas: [.anchor, .bevel, .overlap, .prism, .trio, .turn])

    /// ag-081 (recipe 8, search 657): 8 × 5 with two free sources.
    static let wide: GeodeAuthoredLiteral = GeodeAuthoredLiteral(
        id: "ag-081", size: [8, 5], cuts: [1, 1, 2, 2], start: "3.1/3,7.2/2,7.4/3", locked: [1],
        targets: [5, 2, 6, 0, 0, 7, 5, 7], target: "2.1/5,7.2/2,6.2/7",
        edits: "s0 turn 5,s0 step 4,s2 turn 7,s2 step 5,s2 step 6",
        ideas: [.anchor, .bevel, .prism, .spill, .trio, .turn, .twin, .wide])

    /// ag-041: three cut corners, one locked source.
    static let bevel: GeodeAuthoredLiteral = GeodeAuthoredLiteral(
        id: "ag-041", size: [7, 5], cuts: [1, 1, 1, 0], start: "1.2/7,1.4/1", locked: [0],
        targets: [4, 1, 3, 4, 0, 1, 3, 0], target: "1.2/7,3.2/2", edits: "s1 turn 2,s1 step 7,s1 step 7",
        ideas: [.anchor, .bevel, .spill, .turn])

    /// ag-061: the hidden setting `2.3/3,1.1/4,3.4/7` names the two free sources the other way round.
    static let trio: GeodeAuthoredLiteral = GeodeAuthoredLiteral(
        id: "ag-061", size: [4, 5], cuts: [1, 2, 1, 1], start: "1.1/1,2.1/7,3.4/7", locked: [2],
        targets: [6, 4, 1, 7, 7, 6, 1, 1], target: "1.1/4,2.3/3,3.4/7",
        edits: "s0 turn 4,s1 turn 3,s1 step 1,s1 step 3",
        ideas: [.anchor, .bevel, .prism, .spill, .trio, .turn, .twin])

    /// The ten authored levels and four generated ones; every idea is used by one of them and absent from another.
    /// ag-012 uses none; ag-048 cuts three corners; ag-091 is 8 high and 7 wide; ag-094 takes four steps with two
    /// sources, three at most with one.
    static func ideaLevels() -> [GeodeAuthoredLiteral] {
        var list: [GeodeAuthoredLiteral] = [overlap, wide, bevel, trio]
        list.append(GeodeAuthoredLiteral(
            id: "ag-001", size: [5, 4], cuts: [0, 0, 0, 0], start: "1.1/0", locked: [],
            targets: [0, 0, 0, 0, 7, 0, 0, 0], target: "1.2/4", edits: "s0 turn 4,s0 step 2", ideas: [.turn]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-002", size: [4, 4], cuts: [0, 0, 0, 0], start: "1.1/6", locked: [],
            targets: [6, 0, 4, 0, 0, 0, 1, 0], target: "1.1/0", edits: "s0 turn 0", ideas: [.spill, .turn]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-021", size: [5, 4], cuts: [0, 0, 0, 0], start: "2.3/3,2.2/7", locked: [],
            targets: [3, 0, 5, 0, 7, 0, 5, 0], target: "2.3/0,2.2/4", edits: "s0 turn 0,s1 turn 4",
            ideas: [.spill, .turn, .twin]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-022", size: [5, 5], cuts: [0, 0, 0, 0], start: "2.4/0,4.3/7", locked: [1],
            targets: [6, 0, 1, 0, 2, 0, 5, 0], target: "4.2/4,4.3/7", edits: "s0 turn 4,s0 step 7,s0 step 7",
            ideas: [.anchor, .turn]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-042", size: [7, 5], cuts: [1, 2, 1, 2], start: "1.2/5,4.4/5", locked: [],
            targets: [1, 0, 6, 4, 3, 6, 4, 0], target: "1.2/5,2.3/1", edits: "s1 turn 1,s1 step 4,s1 step 5",
            ideas: [.bevel, .prism, .spill, .turn, .twin]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-082", size: [5, 6], cuts: [2, 2, 1, 2], start: "1.4/4,3.5/3,4.4/1", locked: [0, 2],
            targets: [1, 7, 2, 3, 6, 0, 0, 0], target: "1.4/4,2.1/2,4.4/1",
            edits: "s1 turn 2,s1 step 5,s1 step 5,s1 step 6,s1 step 7",
            ideas: [.anchor, .bevel, .overlap, .prism, .spill, .trek, .trio, .turn]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-012", size: [6, 4], cuts: [0, 0, 0, 0], start: "4.1/0", locked: [],
            targets: [7, 0, 0, 0, 0, 0, 0, 0], target: "5.2/0", edits: "s0 step 1", ideas: []))
        list.append(GeodeAuthoredLiteral(
            id: "ag-048", size: [7, 5], cuts: [2, 1, 1, 0], start: "6.3/3,1.4/2", locked: [],
            targets: [7, 0, 3, 6, 0, 0, 1, 0], target: "6.1/0,1.4/2", edits: "s0 turn 0,s0 step 5,s0 step 7",
            ideas: [.bevel, .spill, .turn, .twin]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-091", size: [7, 8], cuts: [0, 2, 0, 2], start: "3.4/4,5.5/7,3.2/4", locked: [2],
            targets: [6, 0, 3, 0, 7, 0, 5, 3], target: "6.5/3,5.4/7,3.2/4",
            edits: "s0 turn 3,s0 step 0,s0 step 0,s0 step 1,s1 step 6",
            ideas: [.anchor, .bevel, .spill, .trio, .turn, .twin, .wide]))
        list.append(GeodeAuthoredLiteral(
            id: "ag-094", size: [6, 5], cuts: [0, 2, 1, 2], start: "1.1/4,4.1/7,5.2/6", locked: [0],
            targets: [6, 0, 3, 4, 7, 6, 1, 3], target: "1.1/4,4.4/7,5.3/3",
            edits: "s1 step 2,s1 step 1,s1 step 3,s2 turn 3,s2 step 2",
            ideas: [.anchor, .bevel, .spill, .trio, .turn, .twin]))
        return list
    }

    /// Band indices 0 and 1 (§Fixtures, spec §Model predictions, research D1).
    static let bandFigures: [GeodeBandFigures] = [
        GeodeBandFigures(band: 0, attempts: 236, solves: 25, work: 3_149, searches: [149, 3],
                         rejections: ["ambiguous": 210, "invalidLevel": 1, "outOfBand": 2, "repeatGoal": 5],
                         refused: [[4, 5], [9, 8], [12, 4], [12, 35], [15, 13]], reason: "repeatGoal"),
        GeodeBandFigures(band: 1, attempts: 309, solves: 21, work: 5_776, searches: [39, 7],
                         rejections: ["ambiguous": 278, "duplicate": 1, "invalidLevel": 1, "outOfBand": 11],
                         refused: [[11, 0]], reason: "duplicate"),
    ]

    /// The attempt of recipe 7 (ag-062), made once per process.
    static let overlapAttempt: Compiler.Candidate = attempt(band: 3, seed: recipeSeed(7, search: 100)).result

    /// The attempt of recipe 8 (ag-081), made once per process.
    static let wideAttempt: Compiler.Candidate = attempt(band: 4, seed: recipeSeed(8, search: 657)).result
}

@Suite struct AuroraGeodeCompilerTests {
    typealias Fixtures = GeodeCompilerFixtures
    typealias Compiler = AuroraGeodeCompiler
    typealias Manifest = AuroraGeodeCurriculumManifest
    typealias Entry = AuroraGeodeCurriculumEntry
    typealias Failure = AuroraGeodeCurriculumError
    typealias Level = AuroraGeodeLevel

    // MARK: T-R03G2303-007 — the stages

    @Test func constantsAreTheContracts() {
        #expect(Compiler.workBudget == 1_000_000)
        #expect(Compiler.maxRepairs == 3)
        #expect(Compiler.goalCap == 2)
        #expect(Compiler.authoredSeedBase == 1_000)
        #expect(Compiler.shellTargets == Fixtures.shellTargets)
    }

    @Test func carrierExistsExactlyWhenEverySideIsLeft() {
        var found: Int = 0
        var wrong: [String] = []
        for width in 4...10 {
            for height in 4...10 {
                let most: Int = min(width, height) - 2
                let base: Int = most + 1
                for code in 0..<(base * base * base * base) {
                    let ne: Int = code / (base * base * base)
                    let nw: Int = (code / (base * base)) % base
                    let sw: Int = (code / base) % base
                    let se: Int = code % base
                    let across: Int = min(width - nw - ne, width - sw - se)
                    let upward: Int = min(height - nw - sw, height - ne - se)
                    let expected: Bool = min(across, upward) >= 1
                    let cuts: [Int] = [ne, nw, sw, se]
                    let carrier: Level? = Compiler.carrier(width: width, height: height, cuts: cuts)
                    if carrier != nil { found += 1 }
                    var good: Bool = (carrier != nil) == expected
                    if let carrier {
                        good = good && carrier.id == "ag-shell" && carrier.width == width && carrier.height == height
                        good = good && carrier.cuts == cuts && carrier.targets == Fixtures.shellTargets
                        good = good && carrier.sourceX == [width / 2] && carrier.sourceY == [height / 2]
                        good = good && carrier.aims == [0] && carrier.locked.isEmpty && carrier.budget == 1
                    }
                    if !good && wrong.count < 5 { wrong.append("\(width)x\(height) \(cuts)") }
                }
            }
        }
        // MODEL: 21,412 of the 49,420 cut sets leave every side at least 1 long.
        #expect(found == 21_412)
        #expect(wrong.isEmpty, "first wrong cut sets: \(wrong)")
    }

    @Test(arguments: GeodeCompilerFixtures.firstDrafts)
    func draftFollowsTheDrawOrder(first: GeodeFirstDraft) throws {
        #expect(Fixtures.slotSeed(band: first.band, slot: 2, attempt: 0) == first.seed)
        var random: SeededRandom = SeededRandom(seed: first.seed)
        let draft: Compiler.GeodeDraft = try Compiler.draft(Fixtures.shape(first.band), random: &random).get()
        #expect(draft.width == first.size[0])
        #expect(draft.height == first.size[1])
        #expect(draft.cuts == first.cuts)
        #expect(draft.hidden.line == first.hidden)
        #expect(draft.prelocked == first.prelocked)
        #expect(random == Fixtures.advanced(seed: first.seed, draws: first.draftDraws))
        let shell: Level = try #require(Compiler.shell(draft, locked: draft.prelocked))
        #expect(shell.id == "ag-key")
        #expect(shell.budget == 40)
        #expect(shell.width == first.size[0])
        #expect(shell.height == first.size[1])
        #expect(shell.cuts == first.cuts)
        #expect(shell.startSetting == draft.hidden)
        #expect(shell.locked == first.prelocked)
        #expect(shell.targets == Fixtures.shellTargets)
        let targets: [Int] = try #require(Compiler.targets(of: draft))
        #expect(targets == first.targets)
        #expect(targets == AuroraGeodeReference.aurora(shell, draft.hidden))
        let count: Compiler.PlacementCount = try #require(Compiler.placements(shell, targets: targets))
        #expect(count.placements.count == first.placements)
        let whole = Fixtures.attempt(band: first.band, seed: first.seed)
        #expect(Fixtures.outcome(whole.result) == first.reason)
        #expect(whole.random == Fixtures.advanced(seed: first.seed, draws: first.draws))
        #expect(Fixtures.solves(whole.events) == 0, "refused before the solver")
    }

    @Test func aDraftWithoutASideIsRefusedAsShape() {
        // MODEL: 14 of the first 100 probe attempts of band index 3 leave a side shorter than 1 (E6).
        var refused: Int = 0
        for attempt in 0..<100 {
            let seed: UInt64 = Fixtures.probeSeed(band: 3, attempt: attempt)
            var random: SeededRandom = SeededRandom(seed: seed)
            let drafted: Result<Compiler.GeodeDraft, CurriculumRejection> = Compiler.draft(Fixtures.shape(3),
                                                                                           random: &random)
            guard Fixtures.outcome(drafted) == "shape" else { continue }
            refused += 1
            #expect(random == Fixtures.advanced(seed: seed, draws: 6), "attempt \(attempt): six draws only")
        }
        #expect(refused == 14)
    }

    @Test func fanEqualsTheReadout() throws {
        // The fan is read through the counter: with the readout's own masks of one source value as targets, the value
        // must be a placement (its fan is the whole target), and the candidates are exactly the values whose readout
        // masks lie inside that target.
        let crystals: [Level] = [try AuroraGeodeFixtures.solo(), try AuroraGeodeFixtures.bevels(),
                                 try AuroraGeodeFixtures.cxSpill()]
        for level in crystals {
            var values: [AuroraGeodeSource] = []
            var fans: [[Int]] = []
            for point in AuroraGeodeReference.interior(level) {
                for aim in 0..<8 {
                    let source: AuroraGeodeSource = AuroraGeodeSource(x: point.x, y: point.y, aim: aim)
                    values.append(source)
                    fans.append(AuroraGeodeCrystal.readout(level, AuroraGeodeSetting(sources: [source])).aurora)
                }
            }
            var wrong: [String] = []
            for index in 0..<values.count {
                var inside: [AuroraGeodeSource] = []
                var equal: [String] = []
                for other in 0..<values.count where Self.isInside(fans[other], fans[index]) {
                    inside.append(values[other])
                    if fans[other] == fans[index] { equal.append(values[other].text) }
                }
                let count: Compiler.PlacementCount? = Compiler.placements(level, targets: fans[index])
                let good: Bool = count?.candidates == inside && count.map(Fixtures.texts) == equal
                if !good && wrong.count < 5 { wrong.append(values[index].text) }
            }
            #expect(wrong.isEmpty, "\(level.id): first wrong values \(wrong)")
        }
    }

    /// Whether every band of `fan` is also in `other`, facet by facet.
    static func isInside(_ fan: [Int], _ other: [Int]) -> Bool {
        for facet in 0..<8 where fan[facet] & ~other[facet] != 0 { return false }
        return true
    }

    @Test(arguments: GeodeSolverPart.allCases)
    func counterEqualsTheSolver(part: GeodeSolverPart) throws {
        switch part {
        case .small:
            var counts: Set<Int> = []
            let levels: [Level] = try AuroraGeodeSolverFixtures.small()
            #expect(levels.count == 24)
            for level in levels {
                let solved: (solutions: Int, certificate: ProductRefutation?)
                switch try AuroraGeodeSolver.solve(level) {
                case let .solved(witness), let .trivial(witness):
                    solved = (solutions: witness.solutionCount, certificate: witness.certificate)
                case let .stranded(solutionCount, _, _, certificate):
                    solved = (solutions: solutionCount, certificate: certificate)
                case let .unsolvable(_, certificate):
                    solved = (solutions: 0, certificate: certificate)
                case .undecided:
                    Issue.record("\(level.id): undecided")
                    continue
                }
                counts.insert(try Self.compare(level, solutions: solved.solutions, certificate: solved.certificate))
            }
            // MODEL: every count from 0 to 4 occurs.
            #expect(counts == [0, 1, 2, 3, 4])
        case .band0:
            try Self.compareAccepted(band: 0, attempts: 0...216, expected: 20)
        case .band1:
            try Self.compareAccepted(band: 1, attempts: 0...240, expected: 20)
        case .band2First:
            try Self.compareAccepted(band: 2, attempts: 0...45, expected: 5)
        case .band2Second:
            try Self.compareAccepted(band: 2, attempts: 46...87, expected: 5)
        case .band2Third:
            try Self.compareAccepted(band: 2, attempts: 88...128, expected: 10)
        }
    }

    /// The accepted probe drafts of band index `band` among `attempts`; MODEL: `expected` of them, 20 in the parts of a
    /// band together, the last at the last attempt.
    static func compareAccepted(band: Int, attempts: ClosedRange<Int>, expected: Int) throws {
        var accepted: Int = 0
        var last: Int = -1
        for attempt in attempts {
            let result: Compiler.Candidate = Fixtures.attempt(
                band: band, seed: Fixtures.probeSeed(band: band, attempt: attempt)).result
            guard case .success(let found) = result else { continue }
            accepted += 1
            last = attempt
            let witness: AuroraGeodeWitness = found.value.witness
            let count: Int = try compare(found.value.level, solutions: witness.solutionCount,
                                         certificate: witness.certificate)
            #expect(count == 1, "attempt \(attempt): an accepted draft has one placement")
        }
        #expect(accepted == expected)
        #expect(last == attempts.upperBound)
    }

    /// Placements · f! = `solutions`, and every certificate solution is a listed placement. Returns the placements.
    static func compare(_ level: Level, solutions: Int, certificate: ProductRefutation?) throws -> Int {
        let count: Compiler.PlacementCount = try #require(Compiler.placements(level, targets: level.targets),
                                                          "\(level.id): no count")
        let orders: Int = Fixtures.factorial(level.freeSources.count)
        #expect(count.placements.count * orders == solutions, "\(level.id): \(count.placements.count) placements")
        let proof: ProductRefutation = try #require(certificate, "\(level.id): no certificate")
        let listed: Set<String> = Set(Fixtures.texts(count))
        #expect(listed.count == count.placements.count, "\(level.id): a placement is listed twice")
        #expect(proof.solutions.count == solutions, "\(level.id): the certificate's solutions")
        for values in proof.solutions {
            let setting: AuroraGeodeSetting = try #require(AuroraGeodeCrystal.setting(level, values: values))
            #expect(listed.contains(Fixtures.freePlacement(level, setting)), "\(level.id): \(setting.line) not listed")
        }
        return count.placements.count
    }

    @Test func counterEqualsAPlainCount() throws {
        var several: Int = 0
        var most: Int = 0
        for band in 0...1 {
            for attempt in 0..<15 {
                let label: String = "band index \(band) attempt \(attempt)"
                var random: SeededRandom = SeededRandom(seed: Fixtures.probeSeed(band: band, attempt: attempt))
                let draft: Compiler.GeodeDraft = try Compiler.draft(Fixtures.shape(band), random: &random).get()
                let shell: Level = try #require(Compiler.shell(draft, locked: draft.prelocked), "\(label)")
                let targets: [Int] = AuroraGeodeReference.aurora(shell, draft.hidden)
                var plain: Set<String> = []
                var solving: Int = 0
                for setting in AuroraGeodeFixtures.allSettings(shell)
                where AuroraGeodeReference.aurora(shell, setting) == targets {
                    solving += 1
                    plain.insert(Fixtures.freePlacement(shell, setting))
                }
                let count: Compiler.PlacementCount = try #require(Compiler.placements(shell, targets: targets),
                                                                  "\(label)")
                let texts: [String] = Fixtures.texts(count)
                #expect(texts.count == plain.count, "\(label): \(texts.count) counted, \(plain.count) plain")
                #expect(Set(texts) == plain, "\(label): the placements differ")
                #expect(solving == plain.count * Fixtures.factorial(shell.freeSources.count), "\(label)")
                #expect(Self.isListed(count), "\(label): order of the candidates or placements")
                if plain.count > 1 { several += 1 }
                most = max(most, plain.count)
            }
        }
        // MODEL: 27 of the 30 drafts have more than one placement, at most 188.
        #expect(several == 27)
        #expect(most == 188)
    }

    /// Candidates by point (y, then x), then aim; placements ascending, each with ascending indices on two points.
    static func isListed(_ count: Compiler.PlacementCount) -> Bool {
        var last: Int = -1
        for source in count.candidates {
            let place: Int = (source.y * 100 + source.x) * 8 + source.aim
            if place <= last { return false }
            last = place
        }
        var before: [Int] = []
        for placement in count.placements {
            if !before.isEmpty && !before.lexicographicallyPrecedes(placement) { return false }
            before = placement
            guard placement.count == 2 else { continue }
            if placement[0] >= placement[1] { return false }
            let first: AuroraGeodeSource = count.candidates[placement[0]]
            let second: AuroraGeodeSource = count.candidates[placement[1]]
            if first.x == second.x && first.y == second.y { return false }
        }
        return true
    }

    @Test func counterRefusesThreeFreeSources() throws {
        let first: GeodeFirstDraft = Fixtures.firstDrafts[3]
        let draft: Compiler.GeodeDraft = Compiler.GeodeDraft(
            width: first.size[0], height: first.size[1], cuts: first.cuts,
            hidden: AuroraGeodeFixtures.setting(first.hidden), prelocked: first.prelocked)
        let three: Level = try #require(Compiler.shell(draft, locked: []))
        #expect(three.freeSources.count == 3)
        #expect(Compiler.placements(three, targets: first.targets) == nil)
        let four: Level = try AuroraGeodeFixtures.wide()
        #expect(four.freeSources.count == 4)
        #expect(Compiler.placements(four, targets: four.targets) == nil)
        let two: Level = try #require(Compiler.shell(draft, locked: [2]))
        #expect(Compiler.placements(two, targets: first.targets) != nil)
    }

    /// The draft that `seed` gives in band index `band`.
    static func drafted(band: Int, seed: UInt64) throws -> Compiler.GeodeDraft {
        var random: SeededRandom = SeededRandom(seed: seed)
        return try Compiler.draft(Fixtures.shape(band), random: &random).get()
    }

    /// The repair of `draft` and every count it made.
    static func repair(_ draft: Compiler.GeodeDraft, targets: [Int], mostLocked: Int)
        -> (result: Result<Compiler.Repaired, CurriculumRejection>, counts: [Compiler.PlacementCount]) {
        var counts: [Compiler.PlacementCount] = []
        let result: Result<Compiler.Repaired, CurriculumRejection> = Compiler.repaired(
            draft, targets: targets, mostLocked: mostLocked,
            onCount: { (count: Compiler.PlacementCount) -> Void in counts.append(count) })
        return (result: result, counts: counts)
    }

    @Test func repairLocksTheRuledSource() throws {
        // Counterexample 2b (MODEL): band 4, slot 2, attempt 3.
        let seed: UInt64 = Fixtures.slotSeed(band: 3, slot: 2, attempt: 3)
        let draft: Compiler.GeodeDraft = try Self.drafted(band: 3, seed: seed)
        #expect(draft.width == 6)
        #expect(draft.height == 6)
        #expect(draft.cuts == [2, 2, 2, 1])
        #expect(draft.hidden.line == "3.3/5,3.2/0,2.4/5")
        #expect(draft.prelocked == [1])
        let targets: [Int] = [2, 4, 0, 1, 3, 6, 5, 1]
        #expect(Compiler.targets(of: draft) == targets)
        let made = Self.repair(draft, targets: targets, mostLocked: 2)
        #expect(Fixtures.outcome(made.result) == "ambiguous")
        try #require(made.counts.count == 2)
        let texts: [String] = Fixtures.texts(made.counts[0])
        #expect(texts.count == 107)
        let hidden: String = "2.4/5,3.3/5"
        #expect(texts.contains(hidden))
        var others: [String] = []
        for text in texts where text != hidden { others.append(text) }
        #expect(others.first == "2.1/4,4.2/4", "the competitor uses neither hidden value")
        var leftBy: [Int] = [0, 0]
        for text in others {
            if text.contains("3.3/5") { leftBy[0] += 1 }
            if text.contains("2.4/5") { leftBy[1] += 1 }
        }
        #expect(leftBy == [6, 26], "other placements left by a lock on s0 and on s2")
        // The second count is the count with s0 and s1 locked, so s0 was chosen.
        let locked: Level = try #require(Compiler.shell(draft, locked: [0, 1]))
        #expect(made.counts[1] == Compiler.placements(locked, targets: targets))
        #expect(made.counts[1].placements.count == 7)
        // One lock less allowed: refused after the first count.
        let earlier = Self.repair(draft, targets: targets, mostLocked: 1)
        #expect(Fixtures.outcome(earlier.result) == "ambiguous")
        #expect(earlier.counts.count == 1)
    }

    @Test func repairStopsAtTheMost() throws {
        // Counterexample 2a (MODEL): band 1, slot 2, attempt 0; the source must stay free.
        let first: GeodeFirstDraft = Fixtures.firstDrafts[0]
        let draft: Compiler.GeodeDraft = try Self.drafted(band: 0, seed: first.seed)
        let made = Self.repair(draft, targets: first.targets, mostLocked: 0)
        #expect(Fixtures.outcome(made.result) == "ambiguous")
        #expect(made.counts.count == 1)
        #expect(made.counts.first?.placements.count == 15)
        #expect(made.counts.first?.exits == 144, "eight rays for each of the 18 interior points")
        // A free lock changes nothing: fewer than two sources are free.
        let allowed = Self.repair(draft, targets: first.targets, mostLocked: 1)
        #expect(Fixtures.outcome(allowed.result) == "ambiguous")
        #expect(allowed.counts.count == 1)
    }

    @Test func theFirstDraftOfBandFourWalksToItsStart() throws {
        // MODEL: 15 draws of the draft, the repair locks s1, then 5 draws of the walk.
        let first: GeodeFirstDraft = Fixtures.firstDrafts[3]
        var random: SeededRandom = SeededRandom(seed: first.seed)
        let draft: Compiler.GeodeDraft = try Compiler.draft(Fixtures.shape(3), random: &random).get()
        let made = Self.repair(draft, targets: first.targets, mostLocked: 2)
        let repaired: Compiler.Repaired = try made.result.get()
        #expect(repaired == Compiler.Repaired(locked: [1, 2], rounds: 1, placements: 1))
        var counts: [Int] = []
        for count in made.counts { counts.append(count.placements.count) }
        #expect(counts == [2, 1])
        let start: AuroraGeodeSetting = try Compiler.started(draft, locked: repaired.locked, walk: 4...7,
                                                             random: &random).get()
        #expect(start.line == "2.3/0,2.4/3,1.3/4")
        #expect(random == Fixtures.advanced(seed: first.seed, draws: 20))
        let level: Level = try Compiler.keyLevel(draft, locked: repaired.locked, start: start,
                                                 targets: first.targets).get()
        #expect(level.id == "ag-key")
        #expect(level.budget == 40)
        #expect(level.startSetting == start)
        #expect(level.locked == [1, 2])
        #expect(level.targets == first.targets)
        // One turn (0 to 7) and one step: 2 edits, below the band's 4.
        #expect(Compiler.lowerBound(level, hidden: draft.hidden) == 2)
    }

    // MARK: T-R03G2303-011 — acceptance, keys and ideas

    @Test func counterexample3a() throws {
        // MODEL: band 3, slot 2, attempt 8: a walk that folds (E4).
        let seed: UInt64 = Fixtures.slotSeed(band: 2, slot: 2, attempt: 8)
        var random: SeededRandom = SeededRandom(seed: seed)
        let draft: Compiler.GeodeDraft = try Compiler.draft(Fixtures.shape(2), random: &random).get()
        #expect(draft.hidden.line == "1.3/5,3.1/1")
        let targets: [Int] = try #require(Compiler.targets(of: draft))
        let repaired: Compiler.Repaired = try Self.repair(draft, targets: targets, mostLocked: 1).result.get()
        let start: AuroraGeodeSetting = try Compiler.started(draft, locked: repaired.locked, walk: 3...5,
                                                             random: &random).get()
        #expect(start.line == "1.3/5,3.2/2")
        let level: Level = try Compiler.keyLevel(draft, locked: repaired.locked, start: start, targets: targets).get()
        #expect(Compiler.lowerBound(level, hidden: draft.hidden) == 2)
        guard case .solved(let witness) = try AuroraGeodeSolver.solve(level) else {
            Issue.record("counterexample 3a is not solved")
            return
        }
        #expect(witness.moveCount == 2, "the solver agrees with the lower bound")
        let finished = Self.finish(level, hidden: draft.hidden, band: 2)
        #expect(finished.outcome == "outOfBand")
        #expect(finished.solves == 0, "refused before the solver")
        let whole = Fixtures.attempt(band: 2, seed: seed)
        #expect(Fixtures.outcome(whole.result) == "outOfBand")
        #expect(Fixtures.solves(whole.events) == 0)
    }

    @Test func counterexample3b() throws {
        // MODEL: band 1, slot 2, attempt 441: a walk that comes back (E3).
        let seed: UInt64 = Fixtures.slotSeed(band: 0, slot: 2, attempt: 441)
        var random: SeededRandom = SeededRandom(seed: seed)
        let draft: Compiler.GeodeDraft = try Compiler.draft(Fixtures.shape(0), random: &random).get()
        #expect(draft.hidden.line == "1.3/4")
        let targets: [Int] = try #require(Compiler.targets(of: draft))
        let start: AuroraGeodeSetting = try Compiler.started(draft, locked: [], walk: 1...3, random: &random).get()
        #expect(start.line == "1.3/4")
        #expect(random == Fixtures.advanced(seed: seed, draws: 14), "10 draws of the draft, 4 of the walk")
        #expect(Fixtures.outcome(Compiler.keyLevel(draft, locked: [], start: start, targets: targets))
                    == "invalidLevel")
        let whole = Fixtures.attempt(band: 0, seed: seed)
        #expect(Fixtures.outcome(whole.result) == "invalidLevel")
        #expect(Fixtures.solves(whole.events) == 0)
    }

    @Test func counterexample3c() throws {
        // The committed flagged level (E5): solved in 2 edits, but its commit ends `impossible`.
        let level: Level = try AuroraGeodeSolverFixtures.flag()
        let hidden: AuroraGeodeSetting = AuroraGeodeFixtures.setting("5.1/5,3.4/2")
        var moves: [Int] = []
        let flagged: Result<AuroraGeodeWitness, CurriculumRejection> = Compiler.accept(
            level, hidden: hidden, moves: 2...3, slack: 3,
            onSolve: { (result: AuroraGeodeSolverResult) -> Void in
                if case .solved(let witness) = result { moves.append(witness.moveCount) }
            })
        #expect(moves == [2], "one solve, 2 edits")
        #expect(Fixtures.outcome(flagged) == "unverified")
        let honest: Level = try AuroraGeodeFixtures.locked()
        #expect(Fixtures.outcome(Compiler.accept(honest, hidden: hidden, moves: 2...3, slack: 3)) == "accepted",
                "the same data without the flag")
    }

    @Test func committedFixturesFollowThePlacementRule() throws {
        // Counterexample 1 (E2): two settings and one placement; six settings and three placements.
        let small: Level = try AuroraGeodeFixtures.fxSmall()
        let one: Compiler.PlacementCount = try #require(Compiler.placements(small, targets: small.targets))
        #expect(Fixtures.texts(one) == ["2.1/5,3.1/3"])
        for line in ["3.1/3,2.1/5", "2.1/5,3.1/3"] {
            let witness: AuroraGeodeWitness = try Compiler.accept(small, hidden: AuroraGeodeFixtures.setting(line),
                                                                  moves: 4...4, slack: 2).get()
            #expect(witness.solutionCount == 2, "hidden \(line)")
            #expect(!witness.isUnique, "hidden \(line): one placement, although two settings solve")
            #expect(witness.target.line == "3.1/3,2.1/5")
            #expect(witness.moveCount == 4)
        }
        let detour: Level = try AuroraGeodeSolverFixtures.detour()
        let three: Compiler.PlacementCount = try #require(Compiler.placements(detour, targets: detour.targets))
        #expect(three.placements.count == 3)
        guard case .solved(let witness) = try AuroraGeodeSolver.solve(detour) else {
            Issue.record("the detour level is not solved")
            return
        }
        #expect(witness.solutionCount == 6)
        #expect(Fixtures.outcome(Compiler.accept(detour, hidden: witness.target, moves: 4...4, slack: 2))
                    == "ambiguous")
    }

    @Test func acceptanceChecksUniquenessMovesAndBudget() throws {
        // sf-08 has one free source and two solving settings: 2 is not 1!, so it is ambiguous.
        var seeded: Level?
        for level in try AuroraGeodeSolverFixtures.small() where level.id == "r03-g23-sf-08" { seeded = level }
        let twofold: Level = try #require(seeded)
        #expect(twofold.freeSources.count == 1)
        guard case .solved(let witness) = try AuroraGeodeSolver.solve(twofold) else {
            Issue.record("r03-g23-sf-08 is not solved")
            return
        }
        #expect(witness.solutionCount == 2)
        #expect(Fixtures.outcome(Compiler.accept(twofold, hidden: witness.target, moves: 3...3, slack: 2))
                    == "ambiguous")
        let level: Level = try AuroraGeodeFixtures.locked()
        let hidden: AuroraGeodeSetting = AuroraGeodeFixtures.setting("5.1/5,3.4/2")
        let elsewhere: AuroraGeodeSetting = AuroraGeodeFixtures.setting("5.1/5,3.4/3")
        #expect(Fixtures.outcome(Compiler.accept(level, hidden: elsewhere, moves: 2...2, slack: 2)) == "ambiguous",
                "the only solution is not the hidden placement")
        #expect(Fixtures.outcome(Compiler.accept(level, hidden: hidden, moves: 3...4, slack: 2)) == "outOfBand")
        #expect(Fixtures.outcome(Compiler.accept(level, hidden: hidden, moves: 2...2, slack: 39)) == "overBudget")
        #expect(Fixtures.outcome(Compiler.accept(level, hidden: hidden, moves: 2...2, slack: 38)) == "accepted")
        let boxed: Level = try AuroraGeodeSolverFixtures.boxed()
        #expect(Fixtures.outcome(Compiler.accept(boxed, hidden: boxed.startSetting, moves: 1...9, slack: 2))
                    == "unsolvable", "a stranded level")
        let dark: Level = try AuroraGeodeFixtures.cxOpposite()
        #expect(Fixtures.outcome(Compiler.accept(dark, hidden: dark.startSetting, moves: 1...9, slack: 2))
                    == "unsolvable")
    }

    @Test func aSolvingStartIsAnInvalidLevel() throws {
        let literal: GeodeAuthoredLiteral = Fixtures.overlap
        let draft: Compiler.GeodeDraft = Compiler.GeodeDraft(width: 6, height: 6, cuts: literal.cuts,
                                                             hidden: literal.hidden, prelocked: [0])
        #expect(Fixtures.outcome(Compiler.keyLevel(draft, locked: [0, 2], start: literal.hidden,
                                                   targets: literal.targets)) == "invalidLevel")
        let start: AuroraGeodeSetting = AuroraGeodeFixtures.setting(literal.start)
        let built: Level = try Compiler.keyLevel(draft, locked: [0, 2], start: start, targets: literal.targets).get()
        let expected: Level = try literal.level()
        #expect(built == expected)
    }

    @Test func rebuiltChangesOnlyIdAndBudget() throws {
        let level: Level = try Fixtures.wide.level()
        let expected: Level = try Fixtures.wide.level(id: "ag-081", budget: 7)
        #expect(Compiler.rebuilt(level, id: "ag-081", budget: 7) == expected)
        #expect(Compiler.rebuilt(level, id: "ag-081", budget: 41) == nil)
    }

    @Test func recipesGiveTheStatedLevels() throws {
        let statedOverlap: Level = try Fixtures.overlap.level()
        let overlap: Compiler.Accepted = try Fixtures.overlapAttempt.get().value
        #expect(overlap.level == statedOverlap)
        #expect(overlap.witness.target.line == Fixtures.overlap.target)
        #expect(overlap.witness.moves == Fixtures.edits(Fixtures.overlap.edits))
        #expect(overlap.slack == 2)
        #expect(overlap.repairs == 1)
        let statedWide: Level = try Fixtures.wide.level()
        let wide: Compiler.Accepted = try Fixtures.wideAttempt.get().value
        #expect(wide.level == statedWide)
        #expect(wide.witness.target.line == Fixtures.wide.target)
        #expect(wide.witness.moves == Fixtures.edits(Fixtures.wide.edits))
        #expect(wide.witness.solutionCount == 2)
        #expect(wide.repairs == 0)
        for candidate in [try Fixtures.overlapAttempt.get(), try Fixtures.wideAttempt.get()] {
            let accepted: Compiler.Accepted = candidate.value
            #expect(candidate.order == accepted.witness.moveCount)
            #expect(candidate.fingerprint == accepted.level.fingerprint)
            #expect(candidate.key == Compiler.geometryKey(accepted.level))
            #expect(accepted.goal == Compiler.goalKey(accepted.level))
            #expect(accepted.slot == 0)
            #expect(accepted.attempt == 0)
            let stamped: Compiler.Accepted = accepted.placed(slot: 7, attempt: 31)
            #expect(stamped.slot == 7)
            #expect(stamped.attempt == 31)
            #expect(stamped.level == accepted.level)
        }
    }

    @Test func imagesPreserveSolving() throws {
        for literal in [Fixtures.bevel, Fixtures.overlap, Fixtures.wide] {
            let level: Level = try literal.level()
            let identity: [Int] = Array(0..<level.sourceCount)
            #expect(AuroraGeodeReference.aurora(level, literal.hidden) == level.targets, "\(literal.id)")
            for symmetry in GeodeSymmetryModel.all {
                let label: String = "\(literal.id) \(symmetry)"
                let image: Level = try #require(Compiler.image(level, under: symmetry, relabeling: identity),
                                                "\(label)")
                let mapped: AuroraGeodeSetting = GeodeSymmetryModel.setting(literal.hidden, of: level, under: symmetry,
                                                                            relabeling: identity)
                #expect(AuroraGeodeReference.aurora(image, mapped) == image.targets, "\(label): the mapped target")
                let expected: Level = try GeodeSymmetryModel.image(level, under: symmetry, relabeling: identity)
                #expect(image == expected, "\(label): the image")
            }
        }
    }

    @Test func keysAreEqualUnderEverySymmetryAndRelabeling() throws {
        for candidate in [Fixtures.overlapAttempt, Fixtures.wideAttempt] {
            let level: Level = try candidate.get().value.level
            let size: String = "\(level.width)x\(level.height)"
            let key: String = Compiler.geometryKey(level)
            let goal: String = Compiler.goalKey(level)
            var plain: Set<String> = []
            var made: Set<String> = []
            for symmetry in GeodeSymmetryModel.all {
                for order in IndexPermutations.all(count: level.sourceCount) {
                    let copy: Level = try GeodeSymmetryModel.image(level, under: symmetry, relabeling: order)
                    // The key hashes the canonical JSON without the trailing LF of `level.fingerprint`.
                    plain.insert(CanonicalJSON.fingerprint(copy))
                    if let image = Compiler.image(level, under: symmetry, relabeling: order) {
                        made.insert(CanonicalJSON.fingerprint(image))
                    }
                    #expect(Compiler.geometryKey(copy) == key, "\(size) \(symmetry) \(order)")
                    #expect(Compiler.goalKey(copy) == goal, "\(size) \(symmetry) \(order)")
                }
            }
            // MODEL: the 48 images are 48 different levels.
            #expect(plain.count == 48, "\(size)")
            #expect(made == plain, "\(size): the compiler's 48 images")
            #expect(plain.contains(key), "\(size): the key is the fingerprint of an image")
            #expect(plain.min() == key, "\(size): the least one")
        }
    }

    @Test func keysTellLevelsApart() throws {
        let literal: GeodeAuthoredLiteral = Fixtures.overlap
        let level: Level = try literal.level()
        let key: String = Compiler.geometryKey(level)
        let goal: String = Compiler.goalKey(level)
        let named: Level = try literal.level(id: "ag-062", budget: 6)
        #expect(Compiler.geometryKey(named) == key, "id and budget are not keyed")
        #expect(Compiler.goalKey(named) == goal)
        let moved: Level = try Fixtures.level(id: "ag-key", size: literal.size, cuts: literal.cuts,
                                              start: "2.3/4,5.4/3,4.3/4", locked: literal.locked,
                                              targets: literal.targets, budget: 40)
        #expect(Compiler.geometryKey(moved) != key, "another start is another level")
        #expect(Compiler.goalKey(moved) == goal, "with the same goal")
        let freed: Level = try Fixtures.level(id: "ag-key", size: literal.size, cuts: literal.cuts,
                                              start: literal.start, locked: [0], targets: literal.targets, budget: 40)
        #expect(Compiler.goalKey(freed) != goal, "the locks belong to the goal")
        let relocked: Level = try Fixtures.level(id: "ag-key", size: literal.size, cuts: literal.cuts,
                                                 start: literal.start, locked: [0, 1], targets: literal.targets,
                                                 budget: 40)
        #expect(Compiler.goalKey(relocked) != goal, "as many locks on other sources are another goal")
        let other: Level = try Fixtures.wide.level()
        #expect(Compiler.goalKey(other) != goal)
    }

    @Test func lowerBoundTakesTheBestRelabeling() throws {
        // MODEL: ag-061's hidden setting names its free sources the other way round (5 edits by index, 4 swapped).
        let level: Level = try Fixtures.trio.level()
        #expect(Compiler.lowerBound(level, hidden: AuroraGeodeFixtures.setting("2.3/3,1.1/4,3.4/7")) == 4)
        #expect(Compiler.lowerBound(level, hidden: AuroraGeodeFixtures.setting("1.1/4,2.3/3,3.4/7")) == 4)
        // One free source: a turn and the larger coordinate distance (3 columns, 0 rows).
        let single: Level = try Fixtures.overlap.level()
        #expect(Compiler.lowerBound(single, hidden: Fixtures.overlap.hidden) == 4)
        #expect(Compiler.lowerBound(level, hidden: level.startSetting) == 0)
    }

    @Test func ideasFollowTheirConditions() throws {
        var used: Set<AuroraGeodeIdea> = []
        var lacked: Set<AuroraGeodeIdea> = []
        for literal in Fixtures.ideaLevels() {
            let level: Level = try literal.level()
            let edits: [AuroraGeodeEdit] = Fixtures.edits(literal.edits)
            #expect(PuzzleReplay.replayed(AuroraGeodePuzzle(level: level), moves: edits, from: level.startSetting)
                        == literal.hidden, "\(literal.id): the witness literal")
            let witness: AuroraGeodeWitness = AuroraGeodeWitness(
                target: literal.hidden, moves: edits, solutionCount: 1, searchWork: 1, states: 1, contrast: nil,
                certificate: nil, contradictsFlag: false)
            let ideas: Set<AuroraGeodeIdea> = Compiler.ideas(level, witness: witness)
            for idea in AuroraGeodeIdea.allCases {
                #expect(ideas.contains(idea) == literal.ideas.contains(idea), "\(literal.id): \(idea.rawValue)")
                if literal.ideas.contains(idea) { used.insert(idea) } else { lacked.insert(idea) }
            }
        }
        #expect(used.count == 10, "every idea is on a level of the table")
        #expect(lacked.count == 10, "and off another")
    }

    @Test func introductionsAreTheShapesNewIdeas() {
        let bands: [[AuroraGeodeIdea]] = [[.turn, .spill], [.twin, .anchor], [.bevel, .prism], [.trio, .overlap],
                                          [.wide, .trek]]
        var earlier: Set<AuroraGeodeIdea> = []
        for band in 0..<bands.count {
            for idea in bands[band] { #expect(Compiler.introduction(of: idea) == band, "\(idea.rawValue)") }
            let fresh: Set<AuroraGeodeIdea> = Fixtures.shape(band).ideas.subtracting(earlier)
            #expect(fresh == Set(bands[band]), "band index \(band)")
            earlier.formUnion(bands[band])
        }
        #expect(earlier.count == AuroraGeodeIdea.allCases.count)
    }

    // MARK: T-R03G2303-024 — copies and goals

    /// `finish` with the standard shape of band index `band`: "accepted" or the reason, and the solver runs.
    static func finish(_ level: Level, hidden: AuroraGeodeSetting, band: Int, seen: Set<String> = [],
                       goals: [String: Int] = [:]) -> (outcome: String, solves: Int) {
        var solves: Int = 0
        let result: Result<Compiler.Finished, CurriculumRejection> = Compiler.finish(
            level, hidden: hidden, shape: Fixtures.shape(band), band: band, seen: seen, goals: goals,
            onSolve: { (_: AuroraGeodeSolverResult) -> Void in solves += 1 })
        return (outcome: Fixtures.outcome(result), solves: solves)
    }

    @Test func mirroredAndRelabeledCopiesAreRefused() throws {
        let accepted: Compiler.Accepted = try Fixtures.overlapAttempt.get().value
        let level: Level = accepted.level
        let hidden: AuroraGeodeSetting = Fixtures.overlap.hidden
        let key: String = Compiler.geometryKey(level)
        let copies: [(name: String, symmetry: GridSymmetry, order: [Int])] = [
            (name: "itself", symmetry: .identity, order: [0, 1, 2]),
            (name: "mirrored", symmetry: .mirrorColumns, order: [0, 1, 2]),
            (name: "transposed", symmetry: .transpose, order: [0, 1, 2]),
            (name: "relabeled", symmetry: .identity, order: [2, 0, 1]),
        ]
        for copy in copies {
            let image: Level = try GeodeSymmetryModel.image(level, under: copy.symmetry, relabeling: copy.order)
            let target: AuroraGeodeSetting = GeodeSymmetryModel.setting(hidden, of: level, under: copy.symmetry,
                                                                        relabeling: copy.order)
            if copy.name != "itself" { #expect(image.fingerprint != level.fingerprint, "\(copy.name)") }
            let repeated = Self.finish(image, hidden: target, band: 3, seen: [key])
            #expect(repeated.outcome == "duplicate", "\(copy.name)")
            #expect(repeated.solves == 1, "\(copy.name)")
            #expect(Self.finish(image, hidden: target, band: 2).outcome == "untaught", "\(copy.name)")
            #expect(Self.finish(image, hidden: target, band: 2, seen: [key]).outcome == "untaught", "\(copy.name)")
            #expect(Self.finish(image, hidden: target, band: 3).outcome == "accepted", "\(copy.name)")
        }
        #expect(Self.finish(level, hidden: hidden, band: 3, seen: [level.fingerprint]).outcome == "duplicate",
                "the \"ag-key\" fingerprint alone is enough")
    }

    @Test func aThirdLevelOfOneGoalIsRefused() throws {
        let level: Level = try Fixtures.overlap.level()
        let hidden: AuroraGeodeSetting = Fixtures.overlap.hidden
        let goal: String = Compiler.goalKey(level)
        #expect(Self.finish(level, hidden: hidden, band: 3, goals: [goal: 1]).outcome == "accepted", "the second level")
        #expect(Self.finish(level, hidden: hidden, band: 3, goals: [goal: 2]).outcome == "repeatGoal")
        let key: String = Compiler.geometryKey(level)
        #expect(Self.finish(level, hidden: hidden, band: 3, seen: [key], goals: [goal: 2]).outcome == "duplicate",
                "the seen set is asked first")
        #expect(Self.finish(level, hidden: hidden, band: 3, goals: ["another goal": 2]).outcome == "accepted")
    }

    @Test(arguments: GeodeCompilerFixtures.bandFigures)
    func bandReportsItsFiguresAndRefusals(expected: GeodeBandFigures) throws {
        let band: Int = expected.band
        var attempts: Int = 0
        var slots: [Int] = []
        var searches: [Int] = []
        var solves: Int = 0
        var work: Int = 0
        var disagreements: Int = 0
        var reports: [[String: Int]] = []
        let compiled: (entries: [Entry], rejections: [String: Int]) = try Compiler.compileDetailed(
            Manifest.standard, band: band,
            observe: { (event: Compiler.Event) -> Void in
                switch event {
                case .counted:
                    break
                case .solved(let record):
                    solves += 1
                    work += record.work
                    if !record.agrees || record.band != band { disagreements += 1 }
                case let .filled(_, slot, attempt):
                    slots.append(slot)
                    if slot < 2 { searches.append(attempt) } else { attempts += attempt + 1 }
                case let .compiled(_, rejections):
                    reports.append(rejections)
                }
            })
        #expect(slots == Array(0..<20), "every slot is filled once, in order")
        #expect(searches == expected.searches)
        #expect(attempts == expected.attempts)
        #expect(solves == expected.solves)
        #expect(work == expected.work)
        #expect(disagreements == 0, "the counter equals the solver on every solve")
        #expect(compiled.rejections == expected.rejections)
        #expect(reports == [expected.rejections])
        #expect(compiled.entries.count == 20)
        for pair in expected.refused {
            var seen: Set<String> = []
            var goals: [String: Int] = [:]
            for entry in compiled.entries where entry.slot < pair[0] {
                seen.formUnion(Compiler.seenKeys(of: entry))
                goals[Compiler.goalKey(entry.level), default: 0] += 1
            }
            let seed: UInt64 = Fixtures.slotSeed(band: band, slot: pair[0], attempt: pair[1])
            let label: String = "slot \(pair[0]) attempt \(pair[1])"
            #expect(Fixtures.outcome(Fixtures.attempt(band: band, seed: seed, seen: seen, goals: goals).result)
                        == expected.reason, "\(label)")
            #expect(Fixtures.outcome(Fixtures.attempt(band: band, seed: seed).result) == "accepted",
                    "\(label): alone it is a good level")
        }
    }

    // MARK: T-R03G2303-029 — compile refusals

    /// The error of `body`, or nil when it returns.
    static func failure<Value>(_ body: () throws(Failure) -> Value) -> Failure? {
        do throws(Failure) {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The standard manifest with recipe 0 at search index `search`.
    static func manifest(firstSearch search: Int) throws(Failure) -> Manifest {
        let standard: Manifest = Manifest.standard
        var authored: [AuroraGeodeRecipe] = standard.authored
        let first: AuroraGeodeRecipe = authored[0]
        authored[0] = AuroraGeodeRecipe(band: first.band, position: first.position, idea: first.idea, note: first.note,
                                        search: search)
        return try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes, authored: authored)
    }

    @Test func unfillableBandNamesItsCounts() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [AuroraGeodeBandShape] = standard.shapes
        let first: AuroraGeodeBandShape = shapes[0]
        shapes[0] = AuroraGeodeBandShape(name: first.name, sides: first.sides, mostCut: first.mostCut,
                                         sources: first.sources, prelocked: first.prelocked,
                                         mostLocked: first.mostLocked, walk: first.walk, moves: first.moves,
                                         slack: first.slack, attempts: 1, ideas: first.ideas)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        // MODEL: slot 2's attempt 0 is the first draft of band 1, `ambiguous`.
        let expected: Failure = .exhausted(band: 0, level: 2, rejections: ["ambiguous": 1])
        #expect(Self.failure { () throws(Failure) -> AuroraGeodeCurriculum in try Compiler.compile(manifest) }
                    == expected)
        #expect(Self.failure { () throws(Failure) -> [Entry] in try Compiler.compileBand(manifest, band: 0) }
                    == expected)
    }

    @Test func badRecipesAreRefused() throws {
        // MODEL: search 7 is an accepted level that uses turn and spill; search 0 is ambiguous.
        let search7: Compiler.Accepted = try Fixtures.attempt(band: 0, seed: Fixtures.recipeSeed(0, search: 7))
            .result.get().value
        #expect(Compiler.ideas(search7.level, witness: search7.witness) == [.turn, .spill])
        let early: Manifest = try Self.manifest(firstSearch: 7)
        #expect(Self.failure { () throws(Failure) -> AuroraGeodeCurriculum in try Compiler.compile(early) }
                    == .recipe(index: 0, reason: "idea"))
        let rejected: Manifest = try Self.manifest(firstSearch: 0)
        #expect(Self.failure { () throws(Failure) -> AuroraGeodeCurriculum in try Compiler.compile(rejected) }
                    == .recipe(index: 0, reason: "ambiguous"))
    }

    @Test func bandsAndSlotsOutsideTheirRangeAreRefused() {
        let manifest: Manifest = Manifest.standard
        for band in [-1, 5] {
            #expect(Self.failure { () throws(Failure) -> [Entry] in try Compiler.compileBand(manifest, band: band) }
                        == .shape(band: band, reason: "band"))
            #expect(Self.failure { () throws(Failure) -> Entry in
                try Compiler.compileSlot(manifest, band: band, slot: 2, seen: [], goals: [:])
            } == .shape(band: band, reason: "band"))
        }
        for slot in [-1, 0, 1, 20] {
            #expect(Self.failure { () throws(Failure) -> Entry in
                try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: [], goals: [:])
            } == .shape(band: 0, reason: "position"), "slot \(slot)")
        }
    }
}
