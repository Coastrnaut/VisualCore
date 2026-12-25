// PhotonOrchardCompiler — feature R03-G17-03 T-R03G1703-009, 016 and 021 (agent A) (spec clarifications Q1 … Q9, the
// clarify session of 2026-12-25 (the walk, the trace level, the decoder), §Ideas; research D2 … D9; contract
// specs/r03-g17-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Photon Orchard
// curriculum: the exact level of a recipe, the constructive seeded generator that builds every beam at a hidden target
// and ends it on its own fruit (with the walk record the tests compare with the field's trace), the trace level, the
// twin test through the shared `CurriculumIdeas.firstTwin`, the screen for a second solving setting, the leaf repair
// through the shared `CurriculumRepair.repaired`, the start draw through the shared `CurriculumDraw.start`, the
// acceptance checks through the shared `CurriculumAcceptance.accept`, the geometry key over every lattice symmetry
// (the shared `LatticeSymmetry`) and hue map, the ideas a level uses and the deterministic compilation of a manifest
// (one band of it, or one generated slot of a band) through the shared `CurriculumBandAssembly` and
// `CurriculumBandFiller.fillOne`. Modelled on Color Vaults' compiler (R03-G16-03) and Interference Orchard's
// (R03-G15-03); every game-free step is the shared VisualCore one, never a copy. The beam construction, the trace
// level, the repair rule, the observable key of the twin test and the key images are game rules and stay here.
//
// Generation: spec clarify Q2 steps 1 … 5 are the single source of the draw order (lattice and emitters; beams
// emitter by emitter with their segments; decoys and foliage; the Fisher–Yates prefix of turnable prisms; the target
// check and the twin test). Every draw is `SeededRandom.int(_:)` over an inclusive range; cells are listed x fastest,
// then y, then z; directions are the `LatticeAxis` raw values 0 … 5 ascending. Two guards the spec leaves implicit
// draw nothing: a cell with no direction to draw (a step that stays inside, or a turn other than the reverse) is
// `blocked`, and a shape whose ranges cannot be drawn (no size, a size that is not 3 positive sides, no emitter, a
// negative count, no turnable prism) is `invalidLevel`. The draft has start = target, the shape's slack, no idea and
// no note.
//
// Trace level (spec clarify Q3): the recipe's level ("po-key", budget 60) built at the first turnable setting, in the
// solver's entry order (the first turnable prism outermost, directions 0 … 5 ascending, pinned prisms at their
// target), that the initializer does not refuse; none when every setting solves (then every setting is a twin). Its
// start is never read: `trace` and `readout` read only the setting they are given.
//
// Candidate (spec clarify Q2 steps 6 … 8, Q4): generate; the repair loop (`CurriculumRepair.repaired`, at most 8
// rounds; the probe: the target check, then ``PhotonOrchardCompiler/screen(_:)``: nil `settled`, a setting
// `ambiguous(goal: the target's turnable directions, solutions: [its turnable directions])`); the leaf repair against
// the competitor (``PhotonOrchardCompiler/repair(_:competitor:mostLeaves:)``; nil, or spent rounds: "ambiguous"); n′ =
// `int(moves)`; the start through `CurriculumDraw.start` (sizes 6, half widths 3, moves n′ … n′, 64 tries, the distance
// Σ `RingTurns.distance(from:to:count: 6)`, a draw solves when its level is refused with `startSolved`; nil:
// "noCandidate"); the level ("invalidLevel"); acceptance (`physicalJudge` of the target "targetFails", then
// `PhotonOrchardSolver.solve` within the 4,000,000 work budget, a thrown `PhotonSolverError` "invalidLevel", then the
// shared verdict with largest budget 60 and the replay `PhotonOrchardReplay.verify` on the level rebuilt with budget
// moves + slack, the flag kept, a refused rebuild "unverified"); moves = n′ ("turnsMismatch"); the idea gate
// ("untaught"); the geometry key or the "po-key" fingerprint already seen ("duplicate"). Rejection keys, in the
// order they can arise: blocked, loop, clash, sparse, targetFails, invalidLevel, twin, ambiguous, noCandidate,
// trivial, unsolvable, undecided, uncertified, outOfBand, overBudget, noContrast, unverified, turnsMismatch,
// untaught, duplicate.
//
// Geometry key (spec clarify Q5; research D5): `CanonicalJSON.leastFingerprint` over every image of the orchard at its
// hidden target, one per element of `LatticeSymmetry.symmetries(of:)` times the 24 hue maps h → s · h + r (s = ±1,
// r = 0 … 11; a shift δ → s · δ; all mod 12): {"emitters": rows [x, y, z, direction, hue], "fruits": rows [x, y, z,
// hue], "leaves": rows [x, y, z], "prisms": rows [x, y, z, pinned 0 or 1, shift, target direction], "size": [sx, sy,
// sz]}, each row list sorted ascending. The start, budget, slack, id, idea and note are not keyed.
//
// Ideas (spec §Ideas): `aim` always; `wrap` a witness turn from direction 5 by +1 or from 0 by −1 (replayed from the
// level's start); `tint` a beam that reaches its fruit at the witness target with a final hue other than its
// emitter's; `pinned` a pinned prism; `pair` 2 or more turnable prisms; `leaf` a leaf; `lift` a beam whose cells at the
// witness target (its emitter's cell included) change z; `bruise` a contrast judgement listing a bruised fruit; `trio`
// 3 turnable prisms; `grove` 3 or more emitters. Introduced (band indices 0 … 4): `aim`, `wrap`; `tint`, `pinned`;
// `pair`, `leaf`; `lift`, `bruise`; `trio`, `grove`.
//
// Compilation (spec clarify Q5; research D6, D9): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (the twin test "twin", the repair loop with 0 rounds ("targetFails", "ambiguous"), the
// "po-key" level at budget 60 (its reason code), acceptance with moves 1 … 12 and the recipe's own slack, the idea
// check against its band, the seen check; refused with `recipe(index:reason:)`; never against the band shape), then
// the 18 generated levels of the shared filler sorted by (moves, fingerprint of the "po-key" level). The filler calls
// the candidate closure for positions in ascending order and attempts in ascending order, ending a position at its
// first accepted attempt, so the closure counts both and stamps every accepted candidate with its slot (filler
// position 2 … 19) and attempt (0-based). An authored entry's slot is its position 0 or 1, its attempt 0. Ids po-001 …
// po-100 (`CurriculumText.levelID`); final budget moves + slack; world index / 10 + 1 and tier equal to the world;
// palette and variety from `LevelVarietyPlanner.planCurriculum` over all levels of the manifest (scope "r03-g17");
// `compile` joins the bands through `CurriculumBandAssembly.joinBands` with the geometry key and the position (band,
// index). Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Photon Orchard level compiler (see the file header for the rules). A namespace without state: every member is
/// pure and deterministic; the costs are given per member.
public enum PhotonOrchardCompiler {
    typealias Level = PhotonOrchardLevel
    typealias Field = PhotonOrchardField

    /// The solver work budget per acceptance solve: 4,000,000 visited search nodes
    /// (`PhotonOrchardSolver.defaultBudget`). Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = PhotonOrchardSolver.defaultBudget

    /// The most repair rounds (added leaves) per generated candidate: 8.
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The start draws per candidate: 64.
    static let startTries: Int = 64
    /// The largest offset of a direction from its target in a start draw: 3 (−3 and +3 give the same direction).
    static let directionHalfWidth: Int = 3
    /// The id of the solve and key levels: "po-key" (``PhotonCurriculumManifest/keyID``).
    static let keyID: String = PhotonCurriculumManifest.keyID
    /// The id prefix of catalog levels.
    static let idPrefix: String = "po"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget;
    /// ``PhotonCurriculumManifest/keyBudget``).
    static let solveBudget: Int = PhotonCurriculumManifest.keyBudget
    /// The move range authored recipes are checked against: 1 … 12 (``PhotonCurriculumManifest/moveBounds``).
    static let authoredMoves: ClosedRange<Int> = PhotonCurriculumManifest.moveBounds
    /// The directions of a prism: 6.
    static let ring: Int = PhotonOrchardField.domainSize
    /// The steps of the hue ring: 12.
    static let hueRing: Int = 12
    /// The most turnable prisms the twin test, the screen and the trace level walk: 4 (6⁴ = 1,296 settings).
    static let mostTurnable: Int = PhotonOrchardLevel.maxTurnable
    /// The fewest emitters that make a level `grove`: 3.
    static let groveEmitters: Int = 3

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its size, emitters, prisms (cells and shifts), pinned
    /// prisms, fruits and leaves as given and its start as the prism directions. The hidden target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation (O(objects²), at most
    /// 34 objects) and one judgement of the start (at most 11,540 steps).
    /// - Throws: the first ``PhotonOrchardError`` of the level initializer (`startSolved` when the start solves).
    public static func level(from recipe: PhotonRecipe, id: String,
                             budget: Int) throws(PhotonOrchardError) -> PhotonOrchardLevel {
        try build(recipe, setting: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose prism directions are `setting` (instead of the recipe's start), with `id` and
    /// `budget`: the trace level, the screen and the start draw build through it.
    static func build(_ recipe: PhotonRecipe, setting: PhotonSetting, id: String,
                      budget: Int) throws(PhotonOrchardError) -> PhotonOrchardLevel {
        try PhotonOrchardLevel(id: id, size: recipe.size, emitterCells: recipe.emitterCells,
                               emitterDirections: recipe.emitterDirections, emitterHues: recipe.emitterHues,
                               prismCells: recipe.prismCells, prismShifts: recipe.prismShifts,
                               prismDirections: setting.directions, pinned: recipe.pinned,
                               fruitCells: recipe.fruitCells, fruitHues: recipe.fruitHues,
                               leafCells: recipe.leafCells, budget: budget)
    }

    /// `recipe` with other leaves and/or another start; everything else kept.
    static func copy(_ recipe: PhotonRecipe, leafCells: [[Int]]? = nil, start: PhotonSetting? = nil) -> PhotonRecipe {
        PhotonRecipe(size: recipe.size, emitterCells: recipe.emitterCells, emitterDirections: recipe.emitterDirections,
                     emitterHues: recipe.emitterHues, prismCells: recipe.prismCells, prismShifts: recipe.prismShifts,
                     pinned: recipe.pinned, fruitCells: recipe.fruitCells, fruitHues: recipe.fruitHues,
                     leafCells: leafCells ?? recipe.leafCells, target: recipe.target, start: start ?? recipe.start,
                     slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's lists, the entry's target, the start = the level's directions, the
    /// slack budget − moves, its idea and note. Its geometry key and "po-key" level are those the compilation saw.
    static func recipe(of entry: PhotonCurriculumEntry) -> PhotonRecipe {
        let level: PhotonOrchardLevel = entry.level
        return PhotonRecipe(size: level.size, emitterCells: level.emitterCells,
                            emitterDirections: level.emitterDirections, emitterHues: level.emitterHues,
                            prismCells: level.prismCells, prismShifts: level.prismShifts, pinned: level.pinned,
                            fruitCells: level.fruitCells, fruitHues: level.fruitHues, leafCells: level.leafCells,
                            target: entry.target, start: level.startSetting, slack: level.budget - entry.moveCount,
                            idea: entry.idea, note: entry.note)
    }

    // MARK: Settings

    /// Whether `recipe` has the shape every walk needs: 3 sides, emitter, prism and fruit lists of one length each,
    /// at least one emitter and one prism, and one target direction per prism.
    static func isWellFormed(_ recipe: PhotonRecipe) -> Bool {
        let emitters: Int = recipe.emitterCells.count
        let prisms: Int = recipe.prismCells.count
        guard recipe.size.count == 3, emitters >= 1, prisms >= 1 else { return false }
        guard recipe.emitterDirections.count == emitters, recipe.emitterHues.count == emitters else { return false }
        guard recipe.prismShifts.count == prisms, recipe.target.directions.count == prisms else { return false }
        return recipe.fruitHues.count == recipe.fruitCells.count
    }

    /// The prisms of `recipe` that are not pinned, ascending (the solver's variables).
    static func turnable(_ recipe: PhotonRecipe) -> [Int] {
        var result: [Int] = []
        for prism in 0..<recipe.prismCells.count where !recipe.pinned.contains(prism) { result.append(prism) }
        return result
    }

    /// The target's turnable directions in solver entry order (the goal of the repair and the start draw); nil when
    /// the recipe is not well formed.
    static func goal(_ recipe: PhotonRecipe) -> [Int]? {
        indices(recipe, recipe.target)
    }

    /// The turnable directions of `setting` in solver entry order; nil when the recipe is not well formed or the
    /// setting does not hold one direction per prism.
    static func indices(_ recipe: PhotonRecipe, _ setting: PhotonSetting) -> [Int]? {
        guard isWellFormed(recipe), setting.directions.count == recipe.prismCells.count else { return nil }
        var result: [Int] = []
        for prism in turnable(recipe) { result.append(setting.directions[prism]) }
        return result
    }

    /// `recipe`'s target with the turnable prisms at `values` (solver entry order); nil on a count mismatch, a value
    /// outside 0 … 5 or a recipe that is not well formed.
    static func setting(_ recipe: PhotonRecipe, indices values: [Int]) -> PhotonSetting? {
        let prisms: [Int] = turnable(recipe)
        guard isWellFormed(recipe), values.count == prisms.count else { return nil }
        var result: PhotonSetting = recipe.target
        for position in 0..<prisms.count {
            let value: Int = values[position]
            guard value >= 0, value < ring else { return nil }
            result.directions[prisms[position]] = value
        }
        return result
    }

    /// Whether `setting` is a setting of `recipe` the walks can meet: one direction 0 … 5 per prism and every pinned
    /// prism at its target direction.
    static func isSetting(_ recipe: PhotonRecipe, _ setting: PhotonSetting) -> Bool {
        let count: Int = recipe.prismCells.count
        guard isWellFormed(recipe), setting.directions.count == count else { return false }
        for direction in setting.directions where direction < 0 || direction >= ring { return false }
        for prism in recipe.pinned where prism >= 0 && prism < count {
            if setting.directions[prism] != recipe.target.directions[prism] { return false }
        }
        return true
    }

    /// The turnable settings of a recipe in solver entry order (the first turnable prism slowest, directions 0 … 5
    /// ascending), every other entry as in `base` (the pinned prisms at their target).
    struct Odometer: Sequence, IteratorProtocol {
        /// The setting every yielded setting starts from.
        let base: PhotonSetting
        /// The turnable prisms, ascending.
        let prisms: [Int]
        /// The current direction of every turnable prism.
        var values: [Int]
        /// Whether every setting was yielded.
        var finished: Bool

        /// The settings of `prisms` over `base`; `base` must hold an entry for every prism.
        init(base: PhotonSetting, prisms: [Int]) {
            self.base = base
            self.prisms = prisms
            self.values = Array(repeating: 0, count: prisms.count)
            self.finished = false
        }

        /// The next setting in solver entry order, or nil after the last.
        mutating func next() -> PhotonSetting? {
            guard !finished else { return nil }
            var setting: PhotonSetting = base
            for position in 0..<prisms.count { setting.directions[prisms[position]] = values[position] }
            var position: Int = prisms.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < PhotonOrchardCompiler.ring { break }
                values[position] = 0
                position -= 1
            }
            if position < 0 { finished = true }
            return setting
        }
    }

    /// The turnable settings of `recipe` in solver entry order, the pinned prisms at their target; nil when the recipe
    /// is not well formed or has no or more than 4 turnable prisms.
    static func settings(_ recipe: PhotonRecipe) -> Odometer? {
        let prisms: [Int] = turnable(recipe)
        guard isWellFormed(recipe), !prisms.isEmpty, prisms.count <= mostTurnable else { return nil }
        return Odometer(base: recipe.target, prisms: prisms)
    }

    // MARK: Trace level, twin test and screen

    /// What the search for the trace level found.
    enum TraceSearch: Sendable {
        /// The trace level and the number of level builds it took (1 … 6^m).
        case found(PhotonOrchardLevel, builds: Int)
        /// Every turnable setting solves (each level build was refused with `startSolved`): no trace level.
        case allSolve
        /// The recipe is not well formed, has no or more than 4 turnable prisms, or its level is refused for a reason
        /// other than `startSolved` (which then refuses every setting alike).
        case refused
    }

    /// The search for the trace level of `recipe` (spec clarify Q3; see the file header): the "po-key" level at
    /// budget 60 built at each turnable setting in solver entry order until the initializer accepts one.
    ///
    /// Deterministic. Cost: at most 6^m level builds (216 for the catalog's shapes, 1,296 for any level), each one
    /// level validation and one judgement.
    static func traceSearch(_ recipe: PhotonRecipe) -> TraceSearch {
        guard let walk = settings(recipe) else { return .refused }
        var builds: Int = 0
        for setting in walk {
            builds += 1
            do throws(PhotonOrchardError) {
                let level: PhotonOrchardLevel = try build(recipe, setting: setting, id: keyID, budget: solveBudget)
                return .found(level, builds: builds)
            } catch {
                if error.code != .startSolved { return .refused }
            }
        }
        return .allSolve
    }

    /// The trace level of `recipe` (see the file header): the level every key and path is read through; nil when
    /// every turnable setting solves, or the recipe is refused (see ``TraceSearch``).
    static func traceLevel(_ recipe: PhotonRecipe) -> PhotonOrchardLevel? {
        if case .found(let level, _) = traceSearch(recipe) { return level }
        return nil
    }

    /// The first turnable setting of `recipe` other than its target, in the solver's entry order (pinned prisms at
    /// their target), that shows the same beams as the target (`CurriculumIdeas.firstTwin`, key
    /// `PhotonOrchardField.readout(traceLevel, setting).beams`: every beam's cells, hues, final hue and end): a setting
    /// no leaf or fruit can tell from the target. When no trace level exists (every setting solves) every setting is
    /// a twin and the first one other than the target is returned. Nil when the target has no twin, or the recipe is
    /// malformed (lists of unequal length, no or more than 4 turnable prisms) or refused by the level for a reason
    /// other than `startSolved`.
    ///
    /// The fruits' hues and the leaves only enter through the beams. Range: any recipe. Deterministic (no random
    /// source). Cost: the trace level's search (at most 6^m builds) plus at most 6^m readouts (216 for a catalog level,
    /// 1,296 at most), each at most 11,540 steps; the walk stops at the first twin.
    public static func twin(_ recipe: PhotonRecipe) -> PhotonSetting? {
        guard let walk = settings(recipe) else { return nil }
        switch traceSearch(recipe) {
        case .refused:
            return nil
        case .allSolve:
            for setting in walk where setting != recipe.target { return setting }
            return nil
        case .found(let level, _):
            return CurriculumIdeas.firstTwin(walk, target: recipe.target,
                                             key: { (setting: PhotonSetting) -> [BeamReadout] in
                                                 PhotonOrchardField.readout(level, setting).beams
                                             })
        }
    }

    /// The first turnable setting of `recipe` other than the target, in the solver's entry order (pinned prisms at
    /// their target), that solves the recipe: the level built at it is refused with `startSolved` (research D3). Nil
    /// when none does, or the recipe is malformed (see ``twin(_:)``) or refused for another reason.
    ///
    /// The level is built at most until one setting is accepted; that level is then judged with
    /// `PhotonOrchardField.physicalJudge` at every later setting, which is the same test (the initializer refuses
    /// exactly the settings `physicalJudge` solves, and a full setting reads none of the level's own directions); a
    /// refusal other than `startSolved` refuses every setting alike, so the walk ends with nil. Range: any recipe.
    /// Deterministic (no random source). Cost: at most 6^m settings (216 for a catalog level), one judgement each.
    public static func screen(_ recipe: PhotonRecipe) -> PhotonSetting? {
        guard let walk = settings(recipe) else { return nil }
        var judged: PhotonOrchardLevel? = nil
        for setting in walk where setting != recipe.target {
            if let level = judged {
                if Field.physicalJudge(level, setting) == .solved { return setting }
                continue
            }
            do throws(PhotonOrchardError) {
                judged = try build(recipe, setting: setting, id: keyID, budget: solveBudget)
            } catch {
                return error.code == .startSolved ? setting : nil
            }
        }
        return nil
    }

    // MARK: Generation

    /// One beam of a draft as the construction walked it at the hidden target: the cells it entered (every run cell
    /// up to the chosen one, the prism cells and the end fruit's cell; never the emitter's own cell), the hue after
    /// each prism, the hue it ends with and the fruit it ends on (new or shared).
    struct BeamWalk: Sendable, Equatable {
        /// The emitter index, 0 … emitters − 1.
        let emitter: Int
        /// The cells entered, in walk order.
        let cells: [GridPoint]
        /// The hue after each prism entered, in walk order.
        let hues: [HueStep]
        /// The hue the beam arrives at its fruit with.
        let finalHue: HueStep
        /// The fruit the beam ends on.
        let fruit: Int
    }

    /// A drafted recipe (spec clarify Q2 steps 1 … 4) with its walk record.
    struct Draft: Sendable {
        /// The recipe: start = target, the shape's slack, no idea and no note.
        let recipe: PhotonRecipe
        /// Every beam's walk, in emitter order.
        let beams: [BeamWalk]
        /// The number of prisms placed on beams (prisms 0 ..< this); the later prisms are decoys.
        let beamPrisms: Int
    }

    /// What a drafted cell holds during the construction.
    enum Placed: Sendable, Equatable {
        /// An emitter.
        case emitter
        /// Prism k.
        case prism(Int)
        /// Fruit k.
        case fruit(Int)
        /// A leaf.
        case leaf
    }

    /// The cells of the box `size` in draw order: x fastest, then y, then z (index x + sx · (y + sy · z)).
    static func cells(of size: GridPoint) -> [GridPoint] {
        var result: [GridPoint] = []
        guard size.x > 0, size.y > 0, size.z > 0 else { return result }
        for z in 0..<size.z {
            for y in 0..<size.y {
                for x in 0..<size.x { result.append(GridPoint(x: x, y: y, z: z)) }
            }
        }
        return result
    }

    /// The stored form [x, y, z] of a point.
    static func stored(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    /// The point of a stored cell [x, y, z]; nil for a list of another length.
    static func point(_ cell: [Int]) -> GridPoint? {
        guard cell.count == 3 else { return nil }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    /// The neighbour of `cell` along `axis` when it lies inside the box `size`; nil otherwise.
    static func neighbour(_ cell: GridPoint, along axis: LatticeAxis, size: GridPoint) -> GridPoint? {
        guard let next = cell.stepped(along: axis), next.isInside(size: size) else { return nil }
        return next
    }

    /// The cells of `all` that hold no object and that no beam entered, in draw order.
    static func freeCells(_ all: [GridPoint], objects: [GridPoint: Placed], crossed: Set<GridPoint>) -> [GridPoint] {
        var result: [GridPoint] = []
        for cell in all where objects[cell] == nil && !crossed.contains(cell) { result.append(cell) }
        return result
    }

    /// A random draft within `shape` (spec clarify Q2 steps 1 … 4; see the file header), drawing only from `random`:
    /// the recipe (start = target, the shape's slack, no idea, no note) with its walk record, or the first rejection
    /// ("blocked", "loop", "clash", "sparse"; "invalidLevel" only for a shape whose ranges cannot be drawn).
    ///
    /// Deterministic: the same shape and generator state give the same result and leave the same state. Cost:
    /// O(cells) per free-cell list and O(side) per run, at most (emitters · (bends + 1) + decoys + foliage) of each.
    static func draft(_ shape: PhotonBandShape, random: inout SeededRandom) -> Result<Draft, CurriculumRejection> {
        guard !shape.sizes.isEmpty, shape.emitters.lowerBound >= 1, shape.bends.lowerBound >= 0,
              shape.decoys.lowerBound >= 0, shape.foliage.lowerBound >= 0, shape.turnable >= 1 else {
            return .failure(reject("invalidLevel"))
        }
        // (1) Lattice and emitters.
        let drawnSize: [Int] = shape.sizes[random.int(0...(shape.sizes.count - 1))]
        guard drawnSize.count == 3, drawnSize[0] >= 1, drawnSize[1] >= 1, drawnSize[2] >= 1 else {
            return .failure(reject("invalidLevel"))
        }
        let box: GridPoint = GridPoint(x: drawnSize[0], y: drawnSize[1], z: drawnSize[2])
        let all: [GridPoint] = cells(of: box)
        let emitterCount: Int = random.int(shape.emitters)
        var objects: [GridPoint: Placed] = [:]
        var crossed: Set<GridPoint> = []
        var emitterCells: [[Int]] = []
        var emitterDirections: [Int] = []
        var emitterHues: [Int] = []
        var prismCells: [[Int]] = []
        var prismShifts: [Int] = []
        var prismDirections: [Int] = []
        var fruitCells: [[Int]] = []
        var fruitHues: [Int] = []
        var beams: [BeamWalk] = []
        // (2) Beams, emitter by emitter.
        for emitter in 0..<emitterCount {
            let vacant: [GridPoint] = freeCells(all, objects: objects, crossed: crossed)
            guard !vacant.isEmpty else { return .failure(reject("blocked")) }
            let cell: GridPoint = vacant[random.int(0...(vacant.count - 1))]
            var aims: [LatticeAxis] = []
            for axis in LatticeAxis.allCases where neighbour(cell, along: axis, size: box) != nil { aims.append(axis) }
            guard !aims.isEmpty else { return .failure(reject("blocked")) }
            var direction: LatticeAxis = aims[random.int(0...(aims.count - 1))]
            var hue: HueStep = HueStep(wrapping: random.int(0...(hueRing - 1)))
            emitterCells.append(stored(cell))
            emitterDirections.append(direction.rawValue)
            emitterHues.append(hue.rawValue)
            objects[cell] = .emitter
            var bends: Int = random.int(shape.bends)
            var current: GridPoint = cell
            var path: [GridPoint] = []
            var entered: Set<GridPoint> = []
            var hues: [HueStep] = []
            var keys: Set<[Int]> = []
            var fruit: Int = -1
            walking: while true {
                // The run: the empty cells ahead up to the boundary or the first object.
                var run: [GridPoint] = []
                var end: GridPoint? = nil
                var probe: GridPoint = current
                while let next = neighbour(probe, along: direction, size: box) {
                    if objects[next] != nil {
                        end = next
                        break
                    }
                    run.append(next)
                    probe = next
                }
                var options: [GridPoint] = []
                for candidate in run where !crossed.contains(candidate) && !entered.contains(candidate) {
                    options.append(candidate)
                }
                var endIsFruit: Bool = false
                if let stop = end, let held = objects[stop] {
                    switch held {
                    case .prism:
                        options.append(stop)
                    case .fruit(let index):
                        endIsFruit = true
                        if fruitHues[index] == hue.rawValue { options.append(stop) }
                    case .emitter, .leaf:
                        break
                    }
                }
                guard !options.isEmpty else { return .failure(reject(endIsFruit ? "clash" : "blocked")) }
                let chosen: GridPoint = options[random.int(0...(options.count - 1))]
                if let stop = end, chosen == stop {
                    // Follow the object ending the run: a prism turns and tints the beam, a fruit ends it.
                    for step in run {
                        path.append(step)
                        entered.insert(step)
                    }
                    path.append(stop)
                    entered.insert(stop)
                    guard let held = objects[stop] else { return .failure(reject("blocked")) }
                    switch held {
                    case .prism(let index):
                        hue = hue.adding(prismShifts[index])
                        direction = LatticeAxis(rawValue: prismDirections[index]) ?? direction
                        current = stop
                        hues.append(hue)
                        let key: [Int] = [index, direction.rawValue, hue.rawValue]
                        guard !keys.contains(key) else { return .failure(reject("loop")) }
                        keys.insert(key)
                        continue walking
                    case .fruit(let index):
                        fruit = index
                        break walking
                    case .emitter, .leaf:
                        return .failure(reject("blocked"))
                    }
                }
                // A new cell of the run: every run cell up to it is entered.
                for step in run {
                    path.append(step)
                    entered.insert(step)
                    if step == chosen { break }
                }
                if bends > 0 {
                    let shift: Int = shape.shifts ? random.int(0...(hueRing - 1)) : 0
                    var turns: [LatticeAxis] = []
                    for axis in LatticeAxis.allCases where axis != direction.opposite
                        && neighbour(chosen, along: axis, size: box) != nil {
                        turns.append(axis)
                    }
                    guard !turns.isEmpty else { return .failure(reject("blocked")) }
                    let turn: LatticeAxis = turns[random.int(0...(turns.count - 1))]
                    let index: Int = prismCells.count
                    prismCells.append(stored(chosen))
                    prismShifts.append(shift)
                    prismDirections.append(turn.rawValue)
                    objects[chosen] = .prism(index)
                    hue = hue.adding(shift)
                    direction = turn
                    current = chosen
                    hues.append(hue)
                    keys.insert([index, turn.rawValue, hue.rawValue])
                    bends -= 1
                    continue walking
                }
                fruit = fruitCells.count
                fruitCells.append(stored(chosen))
                fruitHues.append(hue.rawValue)
                objects[chosen] = .fruit(fruit)
                break walking
            }
            crossed.formUnion(entered)
            beams.append(BeamWalk(emitter: emitter, cells: path, hues: hues, finalHue: hue, fruit: fruit))
        }
        // (3) Decoys and foliage.
        let beamPrisms: Int = prismCells.count
        guard beamPrisms >= shape.turnable else { return .failure(reject("sparse")) }
        let decoys: Int = random.int(shape.decoys)
        for _ in 0..<decoys {
            let vacant: [GridPoint] = freeCells(all, objects: objects, crossed: crossed)
            guard !vacant.isEmpty else { return .failure(reject("blocked")) }
            let cell: GridPoint = vacant[random.int(0...(vacant.count - 1))]
            let shift: Int = shape.shifts ? random.int(0...(hueRing - 1)) : 0
            let direction: Int = random.int(0...(ring - 1))
            objects[cell] = .prism(prismCells.count)
            prismCells.append(stored(cell))
            prismShifts.append(shift)
            prismDirections.append(direction)
        }
        var leafCells: [[Int]] = []
        let foliage: Int = random.int(shape.foliage)
        for _ in 0..<foliage {
            let vacant: [GridPoint] = freeCells(all, objects: objects, crossed: crossed)
            guard !vacant.isEmpty else { return .failure(reject("blocked")) }
            let cell: GridPoint = vacant[random.int(0...(vacant.count - 1))]
            objects[cell] = .leaf
            leafCells.append(stored(cell))
        }
        // (4) Turnable prisms: a Fisher–Yates prefix over the beam prisms; every other prism pinned.
        var order: [Int] = Array(0..<beamPrisms)
        for position in 0..<shape.turnable { order.swapAt(position, random.int(position...(beamPrisms - 1))) }
        let chosen: Set<Int> = Set(order[0..<shape.turnable])
        var pinned: [Int] = []
        for prism in 0..<prismCells.count where !chosen.contains(prism) { pinned.append(prism) }
        let target: PhotonSetting = PhotonSetting(directions: prismDirections)
        let recipe: PhotonRecipe = PhotonRecipe(
            size: drawnSize, emitterCells: emitterCells, emitterDirections: emitterDirections,
            emitterHues: emitterHues, prismCells: prismCells, prismShifts: prismShifts, pinned: pinned,
            fruitCells: fruitCells, fruitHues: fruitHues, leafCells: leafCells, target: target, start: target,
            slack: shape.slack, idea: nil, note: nil)
        return .success(Draft(recipe: recipe, beams: beams, beamPrisms: beamPrisms))
    }

    /// A random recipe within `shape` (spec clarify Q2 steps 1 … 5; see the file header), drawing only from `random`
    /// in the fixed order of the spec: the draft (start = target, the shape's slack, no idea and no note), or the first
    /// rejection ("blocked", "loop", "clash", "sparse", then "targetFails" or "invalidLevel" from the "po-key" level at
    /// budget 60 built at the hidden target, then "twin" when no trace level exists or the twin test finds a twin;
    /// "invalidLevel" also for a shape whose ranges cannot be drawn).
    ///
    /// Every beam ends on a fruit holding its hue at the hidden target; every turnable prism lies on a beam; decoys are
    /// pinned; every object placed after a beam lies on a cell no beam entered. Range: any shape. Deterministic: the
    /// same shape and generator state give the same result and leave the same state. Cost: the draft (O(cells) per
    /// placement), one level validation at the target, the trace level's search and the twin test (at most 6^m
    /// builds and readouts, 216 for the catalog's shapes).
    public static func generate(_ shape: PhotonBandShape,
                                random: inout SeededRandom) -> Result<PhotonRecipe, CurriculumRejection> {
        let drafted: Draft
        switch draft(shape, random: &random) {
        case .success(let found): drafted = found
        case .failure(let rejection): return .failure(rejection)
        }
        let recipe: PhotonRecipe = drafted.recipe
        if let rejection = targetRejection(recipe) { return .failure(rejection) }
        if twin(recipe) != nil { return .failure(reject("twin")) }
        return .success(recipe)
    }

    // MARK: Repair

    /// `recipe` with one leaf added so that `competitor` no longer solves it while the target still does (research
    /// D4; spec clarify Q2 step 6): the first cell, walking the competitor's beams (`PhotonOrchardField.trace` on the
    /// trace level) in emitter order and path order, that holds no object and that no beam enters at the hidden
    /// target, appended to the leaves. The target's beams are unchanged; the competitor loses a beam. Nil when the
    /// competitor is not a setting of the recipe (one direction 0 … 5 per prism, pinned prisms at their target), when
    /// no trace level exists, when the leaves already number `mostLeaves` or more, or when no such cell exists.
    /// Everything else is kept.
    ///
    /// Range: any recipe and setting; `mostLeaves` any `Int` (at most 16 for a checked shape). Deterministic (no random
    /// source). Cost: the trace level's search (at most 6^m builds) and two traces per beam (at most 11,540 steps
    /// each readout).
    public static func repair(_ recipe: PhotonRecipe, competitor: PhotonSetting,
                              mostLeaves: Int) -> PhotonRecipe? {
        guard isSetting(recipe, competitor), recipe.leafCells.count < mostLeaves,
              let level = traceLevel(recipe) else { return nil }
        var occupied: Set<GridPoint> = []
        let lists: [[[Int]]] = [recipe.emitterCells, recipe.prismCells, recipe.fruitCells, recipe.leafCells]
        for list in lists {
            for cell in list {
                if let found = point(cell) { occupied.insert(found) }
            }
        }
        var lit: Set<GridPoint> = []
        for emitter in 0..<recipe.emitterCells.count {
            for cell in Field.trace(level, recipe.target, emitter: emitter).path { lit.insert(cell) }
        }
        for emitter in 0..<recipe.emitterCells.count {
            for cell in Field.trace(level, competitor, emitter: emitter).path
            where !occupied.contains(cell) && !lit.contains(cell) {
                var leaves: [[Int]] = recipe.leafCells
                leaves.append(stored(cell))
                return copy(recipe, leafCells: leaves)
            }
        }
        return nil
    }

    /// A recipe after the repair loop and the number of rounds it took.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: PhotonRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
    }

    /// `recipe` after the repair rounds (see the file header) through the shared `CurriculumRepair.repaired` with
    /// `maxRounds` rounds (default ``maxRepairs``), the probe ``probe(_:)`` and
    /// ``repair(_:competitor:mostLeaves:)`` with `mostLeaves`; and the rounds made.
    ///
    /// Deterministic. Cost: at most `maxRounds` + 1 probes (each one level validation and one screen) and `maxRounds`
    /// repairs.
    static func repaired(_ recipe: PhotonRecipe, mostLeaves: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let settled: Result<PhotonRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: PhotonRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: PhotonRecipe, competitor: [Int]) -> PhotonRecipe? in
                guard let rival = Self.setting(current, indices: competitor),
                      let fixed = Self.repair(current, competitor: rival, mostLeaves: mostLeaves) else {
                    return nil
                }
                rounds += 1
                return fixed
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// One repair round's probe (spec clarify Q2 step 6, research D3): "invalidLevel" for a recipe that is not well
    /// formed; the level built at the target must be refused with `startSolved` (built: "targetFails"; another
    /// refusal: "invalidLevel"); then ``screen(_:)``: nil `settled`, a setting `ambiguous(goal:solutions:)` with it as
    /// the only solution, both as turnable directions in solver entry order.
    static func probe(_ recipe: PhotonRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
        if let rejection = targetRejection(recipe) { return .failure(rejection) }
        guard let rival = screen(recipe) else { return .success(.settled) }
        guard let values = indices(recipe, rival) else { return .failure(reject("invalidLevel")) }
        return .success(.ambiguous(goal: center, solutions: [values]))
    }

    /// Nil when `physicalJudge` solves the target of `recipe` (the "po-key" level built at the target is refused with
    /// `startSolved`); "targetFails" when that level is built (its start, the target, does not solve); "invalidLevel"
    /// for any other refusal.
    static func targetRejection(_ recipe: PhotonRecipe) -> CurriculumRejection? {
        do throws(PhotonOrchardError) {
            _ = try build(recipe, setting: recipe.target, id: keyID, budget: solveBudget)
            return reject("targetFails")
        } catch {
            return error.code == .startSolved ? nil : reject("invalidLevel")
        }
    }

    // MARK: Start

    /// `recipe` with its start drawn around the target (research D8): `CurriculumDraw.start` over the turnable target
    /// directions with sizes 6, half widths 3, `moves` and 64 tries, the distance Σ `RingTurns.distance(from:to:count:
    /// 6)`, and "solves" read through the level initializer (`startSolved`); the pinned prisms keep their target. Nil
    /// when no try gives a start or the recipe is not well formed.
    ///
    /// Deterministic: 64 · m `int` draws at most. Cost: at most 64 level validations.
    static func started(_ recipe: PhotonRecipe, moves: ClosedRange<Int>,
                        random: inout SeededRandom) -> PhotonRecipe? {
        guard let center = goal(recipe) else { return nil }
        let sizes: [Int] = Array(repeating: ring, count: center.count)
        let widths: [Int] = Array(repeating: directionHalfWidth, count: center.count)
        let drawn: [Int]? = CurriculumDraw.start(
            target: center, sizes: sizes, halfWidths: widths, moves: moves, tries: startTries, random: &random,
            distance: { (draw: [Int]) -> Int? in
                guard draw.count == center.count else { return nil }
                var total: Int = 0
                for index in 0..<draw.count {
                    total += RingTurns.distance(from: draw[index], to: center[index], count: ring)
                }
                return total
            },
            solves: { (draw: [Int]) -> Bool in
                guard let setting = Self.setting(recipe, indices: draw) else { return true }
                do throws(PhotonOrchardError) {
                    _ = try Self.build(recipe, setting: setting, id: keyID, budget: solveBudget)
                    return false
                } catch {
                    return error.code == .startSolved
                }
            })
        guard let values = drawn, let start = setting(recipe, indices: values) else { return nil }
        return copy(recipe, start: start)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (spec clarify Q4; see the file header): the accepted
    /// witness, or the rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided",
    /// "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The move-count, idea and
    /// duplicate checks need the draw, the band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (one `physicalJudge` does not solve is "targetFails", before any
    /// solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay: "unverified").
    /// Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget`` (at most 1,555
    /// nodes), its contrast judgements, at most one level validation and one replay.
    public static func accept(_ level: PhotonOrchardLevel, target: PhotonSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<PhotonWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: PhotonOrchardLevel, target: PhotonSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<PhotonWitness, CurriculumRejection> {
        guard Field.physicalJudge(level, target) == .solved else { return .failure(reject("targetFails")) }
        let result: PhotonSolverResult
        do {
            result = try PhotonOrchardSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: PhotonWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: PhotonWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: PhotonWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return PhotonOrchardReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// One image of an orchard for the geometry key: every object list as rows, each list sorted ascending.
    struct KeyImage: Encodable, Equatable, Sendable {
        /// Rows [x, y, z, direction, hue].
        let emitters: [[Int]]
        /// Rows [x, y, z, hue].
        let fruits: [[Int]]
        /// Rows [x, y, z].
        let leaves: [[Int]]
        /// Rows [x, y, z, pinned 0 or 1, shift, target direction].
        let prisms: [[Int]]
        /// The lattice sides [sx, sy, sz] as given (a kept symmetry maps the box onto itself).
        let size: [Int]
    }

    /// The geometry key of `recipe` (spec clarify Q5; research D5; see the file header): the least `CanonicalJSON`
    /// fingerprint over its images under every lattice symmetry of its box and every hue map h → s · h + r. Recipes
    /// that differ only in a hue rotation, a hue reflection (hues and shifts negated), a lattice symmetry applied to
    /// every cell and direction, the order of the emitters, prisms, fruits or leaves, the start, slack, idea or note
    /// share it; a changed cell, shift, pinned prism or target direction changes it.
    ///
    /// Range: any recipe (a cell that is not 3 coordinates inside the box is keyed as [−1, −1, −1], a direction
    /// outside 0 … 5 as −1, a missing entry of a list as 0). Deterministic (64 lowercase hex characters). Cost: at
    /// most 48 · 24 = 1,152 images (8 · 24 = 192 for three different sides), each O(objects log objects) to build plus
    /// one encoding and one SHA-256.
    public static func geometryKey(_ recipe: PhotonRecipe) -> String {
        let box: GridPoint = boxOf(recipe.size)
        var images: [KeyImage] = []
        for symmetry in LatticeSymmetry.symmetries(of: box) {
            for sign in [1, -1] {
                for rotation in 0..<hueRing {
                    images.append(keyImage(recipe, symmetry: symmetry, sign: sign, rotation: rotation))
                }
            }
        }
        let identity: KeyImage = keyImage(recipe, symmetry: LatticeSymmetry.identity, sign: 1, rotation: 0)
        return CanonicalJSON.leastFingerprint(images) ?? CanonicalJSON.fingerprint(identity)
    }

    /// The box of a stored size: (sx, sy, sz), or (0, 0, 0) (an empty box) for a list of another length.
    static func boxOf(_ size: [Int]) -> GridPoint {
        guard size.count == 3 else { return GridPoint(x: 0, y: 0, z: 0) }
        return GridPoint(x: size[0], y: size[1], z: size[2])
    }

    /// The image of `recipe` under `symmetry` and the hue map h → `sign` · h + `rotation` (see the file header).
    static func keyImage(_ recipe: PhotonRecipe, symmetry: LatticeSymmetry, sign: Int, rotation: Int) -> KeyImage {
        let box: GridPoint = boxOf(recipe.size)
        var emitters: [[Int]] = []
        for index in 0..<recipe.emitterCells.count {
            var row: [Int] = mappedCell(recipe.emitterCells[index], symmetry: symmetry, box: box)
            row.append(mappedDirection(entry(recipe.emitterDirections, index), symmetry: symmetry))
            row.append(RingTurns.wrapped(sign * entry(recipe.emitterHues, index) + rotation, count: hueRing))
            emitters.append(row)
        }
        var fruits: [[Int]] = []
        for index in 0..<recipe.fruitCells.count {
            var row: [Int] = mappedCell(recipe.fruitCells[index], symmetry: symmetry, box: box)
            row.append(RingTurns.wrapped(sign * entry(recipe.fruitHues, index) + rotation, count: hueRing))
            fruits.append(row)
        }
        var leaves: [[Int]] = []
        for cell in recipe.leafCells { leaves.append(mappedCell(cell, symmetry: symmetry, box: box)) }
        var prisms: [[Int]] = []
        for index in 0..<recipe.prismCells.count {
            var row: [Int] = mappedCell(recipe.prismCells[index], symmetry: symmetry, box: box)
            row.append(recipe.pinned.contains(index) ? 1 : 0)
            row.append(RingTurns.wrapped(sign * entry(recipe.prismShifts, index), count: hueRing))
            row.append(mappedDirection(entry(recipe.target.directions, index), symmetry: symmetry))
            prisms.append(row)
        }
        return KeyImage(emitters: sortedRows(emitters), fruits: sortedRows(fruits), leaves: sortedRows(leaves),
                        prisms: sortedRows(prisms), size: recipe.size)
    }

    /// The image [x, y, z] of a stored cell under `symmetry` in `box`; [−1, −1, −1] for a cell that is not 3
    /// coordinates inside the box.
    static func mappedCell(_ cell: [Int], symmetry: LatticeSymmetry, box: GridPoint) -> [Int] {
        guard let found = point(cell), let image = symmetry.image(of: found, in: box) else { return [-1, -1, -1] }
        return stored(image)
    }

    /// The image of a direction raw value under `symmetry`; −1 for a value outside 0 … 5.
    static func mappedDirection(_ direction: Int, symmetry: LatticeSymmetry) -> Int {
        guard let axis = LatticeAxis(rawValue: direction) else { return -1 }
        return symmetry.image(of: axis).rawValue
    }

    /// `rows` sorted ascending (`lexicographicallyPrecedes`).
    static func sortedRows(_ rows: [[Int]]) -> [[Int]] {
        rows.sorted { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
    }

    /// `list[index]`, or 0 outside the list.
    static func entry(_ list: [Int], _ index: Int) -> Int {
        index >= 0 && index < list.count ? list[index] : 0
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "po-key" level at budget 60 (left out when that level is refused).
    static func seenKeys(of entry: PhotonCurriculumEntry) -> [String] {
        let keyed: PhotonRecipe = Self.recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        if let keyLevel = try? Self.level(from: keyed, id: keyID, budget: solveBudget) {
            result.append(keyLevel.fingerprint)
        }
        return result
    }

    // MARK: Ideas

    /// The ideas a level uses (spec §Ideas; see the file header): `aim` always, then `wrap` from `witness`'s turns
    /// replayed from the level's start, `tint` and `lift` from the beams at `witness.target`, `pinned`, `pair`,
    /// `leaf`, `trio` and `grove` from the level, and `bruise` from the witness's contrast judgement.
    ///
    /// Range: any checked level and any witness (a turn the level refuses is skipped; a target of another length is
    /// read as `PhotonOrchardField.readout` reads it). Deterministic. Cost: O(moves · prisms) plus one readout (at most
    /// 11,540 steps).
    public static func ideas(_ level: PhotonOrchardLevel, witness: PhotonWitness) -> Set<PhotonIdea> {
        var result: Set<PhotonIdea> = [.aim]
        var current: PhotonSetting = level.startSetting
        for move in witness.moves {
            if move.control >= 0, move.control < current.directions.count {
                let direction: Int = current.directions[move.control]
                if (direction == ring - 1 && move.direction == 1) || (direction == 0 && move.direction == -1) {
                    result.insert(.wrap)
                }
            }
            if let next = Field.turned(level, current, move) { current = next }
        }
        let beams: [BeamReadout] = Field.readout(level, witness.target).beams
        for beam in beams {
            guard beam.emitter >= 0, beam.emitter < level.emitterCells.count else { continue }
            if case .fruit = beam.end, beam.finalHue != HueStep(wrapping: level.emitterHues[beam.emitter]) {
                result.insert(.tint)
            }
            var previous: Int = entry(level.emitterCells[beam.emitter], 2)
            for cell in beam.path {
                if cell.z != previous { result.insert(.lift) }
                previous = cell.z
            }
        }
        let turnable: [Int] = level.turnablePrisms
        if !level.pinned.isEmpty { result.insert(.pinned) }
        if turnable.count >= 2 { result.insert(.pair) }
        if !level.leafCells.isEmpty { result.insert(.leaf) }
        if turnable.count >= 3 { result.insert(.trio) }
        if level.emitterCells.count >= groveEmitters { result.insert(.grove) }
        if let contrast = witness.contrast, case .unripe(_, let bruised, _) = contrast.reason, !bruised.isEmpty {
            result.insert(.bruise)
        }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec §Ideas): band 0 `aim`, `wrap`; band 1 `tint`,
    /// `pinned`; band 2 `pair`, `leaf`; band 3 `lift`, `bruise`; band 4 `trio`, `grove`. Deterministic. Cost: O(1).
    static func introduction(of idea: PhotonIdea) -> Int {
        switch idea {
        case .aim, .wrap: 0
        case .tint, .pinned: 1
        case .pair, .leaf: 2
        case .lift, .bruise: 3
        case .trio, .grove: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<PhotonIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: PhotonIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its drawn start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels).
    struct Accepted: Sendable {
        /// The settled recipe with its start.
        let recipe: PhotonRecipe
        /// The acceptance witness (found on the "po-key" level; the solver reads neither id nor budget).
        let witness: PhotonWitness
        /// The repair rounds made, 0 … 8.
        let repairs: Int
        /// The filler position 2 … 19, or the authored position 0 or 1.
        let slot: Int
        /// The accepted attempt, 0-based (0 for authored levels).
        let attempt: Int

        /// This value at another slot and attempt.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(recipe: recipe, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random
    /// source, no file input). Cost: the sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``PhotonCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: PhotonCurriculumManifest)
        throws(PhotonCurriculumError) -> PhotonOrchardCurriculum {
        let joined: (entries: [PhotonCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: PhotonCurriculumError.self,
                band: { (band: Int) throws(PhotonCurriculumError)
                    -> (entries: [PhotonCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: PhotonCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: PhotonCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return PhotonOrchardCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                       rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette and variety
    /// exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on the
    /// manifest and `band` (seeds from global level indices). Cost: at most (perBand − 2) · attempts candidates, each
    /// one generation (with its trace level and twin test, at most 216 settings), up to ``maxRepairs`` + 1 screens (at
    /// most 216 settings each), one start draw, one acceptance solve (at most 259 nodes) and one geometry key (at most
    /// 1,152 images), plus the authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``PhotonCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``PhotonCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``PhotonCurriculumError/recipe(index:reason:)`` for an authored recipe whose target has a
    ///   twin ("twin"), whose target fails or that has a second solving setting (the rejection key, "ambiguous"), that
    ///   the level refuses (its refused field's reason code), that fails acceptance (the rejection key), that uses an
    ///   idea introduced after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``PhotonCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: PhotonCurriculumManifest,
                                   band: Int) throws(PhotonCurriculumError) -> [PhotonCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels (see the file header for how each generated
    /// candidate is stamped with its slot and attempt).
    static func compileDetailed(
        _ manifest: PhotonCurriculumManifest, band: Int
    ) throws(PhotonCurriculumError) -> (entries: [PhotonCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: PhotonBandShape = manifest.shapes[band]
        let authored: Int = PhotonCurriculumManifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: PhotonCurriculumManifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: PhotonCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(PhotonCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                // The filler calls this for positions, then attempts, in ascending order and ends a position at its
                // first accepted attempt, so the two counters name the filler's slot and attempt index.
                switch Self.candidate(shape, band: band, random: &random, seen: known) {
                case .success(let found):
                    let stamped: CurriculumCandidate<Accepted> = CurriculumCandidate(
                        value: found.value.placed(slot: slot, attempt: attempt), order: found.order,
                        fingerprint: found.fingerprint, key: found.key)
                    slot += 1
                    attempt = 0
                    return .success(stamped)
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let entries: [PhotonCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "po-key" fingerprints plus
    /// those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation fills it
    /// (research D6).
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and variety
    /// of that index), because its final index depends on the sort of the whole band; ``placed(_:manifest:index:)``
    /// moves it to the index the stored catalog gives it, after which it equals the stored entry. Range: any checked
    /// manifest, any band and slot (outside refused). Deterministic. Cost: at most the shape's attempts candidates (see
    /// ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``PhotonCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position" for
    ///   a slot outside 2 … 19); ``PhotonCurriculumError/exhausted(band:level:rejections:)`` when no attempt is
    ///   accepted, with the slot's global index and own counts; ``PhotonCurriculumError/recipe(index:reason:)`` when
    ///   the final level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: PhotonCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(PhotonCurriculumError) -> PhotonCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = PhotonCurriculumManifest.perBand
        guard slot >= PhotonCurriculumManifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: PhotonBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: PhotonCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id po-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``PhotonCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``PhotonCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``PhotonCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: PhotonCurriculumEntry, manifest: PhotonCurriculumManifest,
                       index: Int) throws(PhotonCurriculumError) -> PhotonCurriculumEntry {
        let perBand: Int = PhotonCurriculumManifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: PhotonWitness(target: entry.target, moves: entry.turns, changedEntries: 0,
                                   solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                   certificate: nil, contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (see the file header): the twin test ("twin", before any solve), the repair loop with
    /// 0 rounds (the target must solve: "targetFails"; a second solving setting: "ambiguous"), the "po-key" level at
    /// budget 60 (its reason code), acceptance with moves 1 … 12 and its own slack, its ideas against `band`
    /// ("untaught"), and records its geometry key and fingerprint in `seen` (a known one: "duplicate"). The band shape
    /// is never consulted. Returns the recipe and its witness at its own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: PhotonRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(PhotonCurriculumError) -> Accepted {
        if twin(recipe) != nil { throw .recipe(index: index, reason: "twin") }
        switch repaired(recipe, mostLeaves: recipe.leafCells.count, maxRounds: 0) {
        case .success: break
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let level: PhotonOrchardLevel
        do throws(PhotonOrchardError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: PhotonWitness
        switch accept(level, target: recipe.target, moves: authoredMoves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        let position: Int = index - band * PhotonCurriculumManifest.authoredPerBand
        return Accepted(recipe: recipe, witness: witness, repairs: 0, slot: position, attempt: 0)
    }

    /// One generation attempt for band `band` (see the file header): generate, repair, start, build, accept, the
    /// move-count check, the idea check and the duplicate check; the candidate (order = moves, fingerprint of the
    /// "po-key" level at budget 60, key the geometry key; slot and attempt 0, stamped by the caller) or the rejection
    /// key.
    static func candidate(_ shape: PhotonBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: PhotonRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(draft, mostLeaves: shape.mostLeaves) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let drawn: Int = random.int(shape.moves)
        guard let recipe = started(fixed.recipe, moves: drawn...drawn, random: &random) else {
            return .failure(reject("noCandidate"))
        }
        let level: PhotonOrchardLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: PhotonWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard witness.moveCount == drawn else { return .failure(reject("turnsMismatch")) }
        guard isTaught(ideas(level, witness: witness), band: band) else { return .failure(reject("untaught")) }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        let accepted: Accepted = Accepted(recipe: recipe, witness: witness, repairs: fixed.rounds, slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: fingerprint,
                                            key: key))
    }

    /// The entries of `band` in final order: global indices, ids po-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "po-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: PhotonCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(PhotonCurriculumError) -> [PhotonCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [PhotonCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * PhotonCurriculumManifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < PhotonCurriculumManifest.authoredPerBand,
                                     varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    static func entry(_ manifest: PhotonCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      authored: Bool, varieties: [LevelVariety]) throws(PhotonCurriculumError)
        -> PhotonCurriculumEntry {
        let recipe: PhotonRecipe = accepted.recipe
        let witness: PhotonWitness = accepted.witness
        let level: PhotonOrchardLevel
        do throws(PhotonOrchardError) {
            level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = index / 10 + 1
        return PhotonCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, turns: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: PhotonCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: PhotonCurriculumManifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused); the `certifiedImpossible` flag is kept.
    static func rebudgeted(_ level: PhotonOrchardLevel, budget: Int) -> PhotonOrchardLevel? {
        try? PhotonOrchardLevel(version: level.version, id: level.id, size: level.size,
                                emitterCells: level.emitterCells, emitterDirections: level.emitterDirections,
                                emitterHues: level.emitterHues, prismCells: level.prismCells,
                                prismShifts: level.prismShifts, prismDirections: level.prismDirections,
                                pinned: level.pinned, fruitCells: level.fruitCells, fruitHues: level.fruitHues,
                                leafCells: level.leafCells, budget: budget,
                                certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g17", palettes dawn, verdant, prism, dusk and aurora;
    /// fruitGlow 0.8 … 1.2 (ripe-fruit emission), glassSheen 0.85 … 1.15 (prism glass highlight), beamPulse 0.9 … 1.1
    /// (beam animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g17", palettes: ["dawn", "verdant", "prism", "dusk", "aurora"],
                                   ranges: [VarietyRange(name: "fruitGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "glassSheen", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "beamPulse", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
